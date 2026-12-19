variable "docker_host" {
  type        = string
  description = "Docker engine endpoint; the workflow sets TF_VAR_docker_host."
}

variable "public_url" {
  type        = string
  description = "Where the space answers from outside; the workflow sets TF_VAR_public_url."
  default     = ""
}

variable "image" {
  type        = string
  description = "The application image by digest, resolved once by the pipeline."
}

# From the environment's secrets (DB_PASSWORD, APP_SECRET) and variable
# (CAT_GREETING), passed by the deploy job as TF_VAR_*.
variable "db_password" {
  type      = string
  sensitive = true
}

variable "app_secret" {
  type      = string
  sensitive = true
}

variable "cat_greeting" {
  type = string
}
