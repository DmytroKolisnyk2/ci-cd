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

# The whole environment is the module. What makes this root integration is the name,
# the two settings below, and the secrets and variable the integration GitHub
# Environment hands the job.
module "stack" {
  source = "../../modules/stack"

  env           = "integration"
  image         = var.image
  db_password   = var.db_password
  app_secret    = var.app_secret
  cat_greeting  = var.cat_greeting
  log_level     = "debug"
  cats_per_page = 5
}

locals {
  # The same material app.py hashes for /ready, built the same way, so the plan
  # shows the hash before anything is deployed.
  fingerprint = {
    app_secret    = var.app_secret == "" ? "unset" : substr(sha256(var.app_secret), 0, 12)
    cat_greeting  = var.cat_greeting
    cats_per_page = 5
    database      = substr(sha256("postgresql://catshop:${var.db_password}@integration-db:5432/catshop"), 0, 12)
    log_level     = "debug"
  }
}
