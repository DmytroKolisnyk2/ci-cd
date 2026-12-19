variable "docker_host" {
  type        = string
  description = "Docker engine endpoint; the workflow sets TF_VAR_docker_host."
}

variable "port" {
  type        = number
  description = "The one host port the space was given; the workflow sets TF_VAR_port."
  default     = 8080
}

variable "bind_ip" {
  type        = string
  description = "Host address the port binds to."
  default     = "127.0.0.1"
}

variable "public_url" {
  type        = string
  description = "Where the space answers from outside; the workflow sets TF_VAR_public_url."
  default     = ""
}

variable "environments" {
  type        = list(string)
  description = "The routes the front door serves, one per environment."
  default     = ["integration", "prod"]
}
