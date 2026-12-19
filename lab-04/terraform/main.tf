terraform {
  required_version = ">= 1.9, < 2.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.9.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
  }
}

# On the course server this is an ssh:// URL for a certificate that lives one
# hour; locally it is the unix socket. Either way it comes in from outside.
provider "docker" {
  host = var.docker_host
}

# Generated here, never written down. It still ends up in the state in
# plaintext, which is why the state is treated as a secret.
resource "random_password" "db" {
  length  = 32
  special = false
}

# A user-defined network: on the default bridge there is no DNS, and the
# proxy could not find the web copies by name.
resource "docker_network" "stack" {
  name = "${var.name}-net"
}

resource "docker_volume" "pgdata" {
  name = "${var.name}-pgdata"
}

resource "docker_image" "postgres" {
  name         = "postgres:16-alpine"
  keep_locally = true
}

resource "docker_image" "nginx" {
  name         = "nginx:1.27-alpine"
  keep_locally = true
}

# No ports block: only containers on the same network can reach it, by name.
resource "docker_container" "db" {
  name    = "${var.name}-db"
  image   = docker_image.postgres.image_id
  restart = "unless-stopped"

  log_driver = local.log_driver
  log_opts   = local.log_opts

  env = [
    "POSTGRES_DB=catshop",
    "POSTGRES_USER=catshop",
    "POSTGRES_PASSWORD=${random_password.db.result}",
  ]

  volumes {
    volume_name    = docker_volume.pgdata.name
    container_path = "/var/lib/postgresql/data"
  }

  networks_advanced {
    name = docker_network.stack.name
  }
}

# One resource, var.replicas copies. The upstream list in the proxy is built
# from this resource's names, so changing the count changes the pool too.
resource "docker_container" "web" {
  count = var.replicas

  name     = "${var.name}-web-${count.index}"
  hostname = "${var.name}-web-${count.index}"
  image    = docker_image.nginx.image_id
  restart  = "unless-stopped"

  log_driver = local.log_driver
  log_opts   = local.log_opts

  # Answers /health and /whoami by itself; there is no application yet.
  upload {
    file    = "/etc/nginx/conf.d/default.conf"
    content = file("${path.module}/web.conf")
  }

  networks_advanced {
    name = docker_network.stack.name
  }
}

# The only container with a published port, and it is bound to the address the
# workflow hands in (loopback on the course server, where Caddy faces the
# internet). Referring to docker_container.web[*].name is what makes Terraform
# create the copies first.
resource "docker_container" "proxy" {
  name    = "${var.name}-proxy"
  image   = docker_image.nginx.image_id
  restart = "unless-stopped"

  log_driver = local.log_driver
  log_opts   = local.log_opts

  upload {
    file    = "/etc/nginx/conf.d/default.conf"
    content = local.proxy_conf
  }

  ports {
    internal = 80
    external = var.port
    ip       = var.bind_ip
  }

  networks_advanced {
    name = docker_network.stack.name
  }
}

locals {
  # Said out loud on every container. Left out, the engine fills in its own
  # daemon-wide default, the provider reads that back as a difference, and
  # log_opts forces replacement: every plan would rebuild every container.
  # Bounded, too: the whole space has 2 GB of disk.
  log_driver = "json-file"
  log_opts = {
    "max-size" = "10m"
    "max-file" = "3"
  }

  proxy_conf = templatefile("${path.module}/nginx.conf.tftpl", {
    backends = docker_container.web[*].name
    port     = 80
  })
}
