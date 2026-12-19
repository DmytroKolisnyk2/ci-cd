terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.9.0"
    }
  }
}

locals {
  log_opts = {
    "max-size" = "10m"
    "max-file" = "3"
  }
}

# Each environment's own network. internal: nothing on it reaches outside, and
# nothing on prod's network can resolve integration's database, or the reverse.
resource "docker_network" "env" {
  name     = "${var.env}-net"
  internal = true
}

resource "docker_volume" "pgdata" {
  name = "${var.env}-pgdata"
}

# keep_locally on both: the two environments are two states pointing at the
# same images, and destroying one must not delete an image the other runs.
resource "docker_image" "postgres" {
  name         = "postgres:16-alpine"
  keep_locally = true
}

resource "docker_image" "app" {
  name         = var.image
  keep_locally = true
}

resource "docker_image" "nginx" {
  name         = "nginx:1.27-alpine"
  keep_locally = true
}

resource "docker_container" "db" {
  name    = "${var.env}-db"
  image   = docker_image.postgres.image_id
  restart = "unless-stopped"

  log_driver = "json-file"
  log_opts   = local.log_opts

  env = [
    "POSTGRES_DB=catshop",
    "POSTGRES_USER=catshop",
    "POSTGRES_PASSWORD=${var.db_password}",
  ]

  volumes {
    volume_name    = docker_volume.pgdata.name
    container_path = "/var/lib/postgresql/data"
  }

  networks_advanced {
    name = docker_network.env.name
  }
}

# One resource, var.replicas copies, all from the same digest.
resource "docker_container" "app" {
  count = var.replicas

  name    = "${var.env}-app-${count.index}"
  image   = docker_image.app.image_id
  restart = "unless-stopped"

  log_driver = "json-file"
  log_opts   = local.log_opts

  env = [
    "APP_ENV=${var.env}",
    "INSTANCE_ID=${var.env}-app-${count.index}",
    "IMAGE_DIGEST=${var.image}",
    "LOG_LEVEL=${var.log_level}",
    "CATS_PER_PAGE=${var.cats_per_page}",
    "CAT_GREETING=${var.cat_greeting}",
    "APP_SECRET=${var.app_secret}",
    "DATABASE_URL=postgresql://catshop:${var.db_password}@${docker_container.db.name}:5432/catshop",
  ]

  networks_advanced {
    name = docker_network.env.name
  }
}

# The environment's own proxy. It sits on two networks: its own, to reach the
# copies, and the front door's, so the front door can reach it by name.
resource "docker_container" "proxy" {
  name    = "${var.env}-proxy"
  image   = docker_image.nginx.image_id
  restart = "unless-stopped"

  log_driver = "json-file"
  log_opts   = local.log_opts

  upload {
    file = "/etc/nginx/conf.d/default.conf"
    content = templatefile("${path.module}/nginx.conf.tftpl", {
      backends = docker_container.app[*].name
      port     = 8080
    })
  }

  networks_advanced {
    name = docker_network.env.name
  }

  networks_advanced {
    name = var.edge_network
  }
}
