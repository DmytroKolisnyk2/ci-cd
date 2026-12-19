terraform {
  required_version = ">= 1.9, < 2.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.9.0"
    }
  }
}

provider "docker" {
  host = var.docker_host
}

# The network both environments' proxies join. It belongs to the front door,
# not to either environment, so destroying integration cannot take it away.
resource "docker_network" "edge" {
  name = "catshop-edge"
}

resource "docker_image" "nginx" {
  name         = "nginx:1.27-alpine"
  keep_locally = true
}

# The one published port in the space. Bound to loopback: Caddy on the server
# is the only thing that faces the internet.
resource "docker_container" "edge" {
  name    = "catshop-edge"
  image   = docker_image.nginx.image_id
  restart = "unless-stopped"

  log_driver = "json-file"
  log_opts = {
    "max-size" = "10m"
    "max-file" = "3"
  }

  upload {
    file = "/etc/nginx/conf.d/default.conf"
    content = templatefile("${path.module}/nginx.conf.tftpl", {
      envs = var.environments
    })
  }

  ports {
    internal = 80
    external = var.port
    ip       = var.bind_ip
  }

  networks_advanced {
    name = docker_network.edge.name
  }
}
