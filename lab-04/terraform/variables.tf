# No default: a default that works on my machine is the one that breaks in CI.
# The workflow sets it as TF_VAR_docker_host.
variable "docker_host" {
  type        = string
  description = "Docker engine endpoint: ssh://user@host on the course server, unix:///var/run/docker.sock locally."
}

variable "port" {
  type        = number
  description = "Host port the proxy publishes on. The workflow sets TF_VAR_port to the one assigned to my space."
  default     = 8080
}

variable "bind_ip" {
  type        = string
  description = "Host address the proxy's port binds to. Loopback, so only the server's own Caddy can reach it."
  default     = "127.0.0.1"
}

# Set by the workflow as TF_VAR_public_url. Empty when run by hand, and then
# the url output falls back to the local address.
variable "public_url" {
  type        = string
  description = "Where the stack answers from outside, e.g. https://grizik.tech/<login>/."
  default     = ""
}

variable "name" {
  type        = string
  description = "Prefix for every container, network and volume this stack creates."
  default     = "catshop"
}

variable "replicas" {
  type        = number
  description = "How many web copies sit behind the proxy."
  default     = 2

  validation {
    condition     = var.replicas >= 2
    error_message = "One copy leaves the proxy nothing to balance and nothing to fail over to."
  }
}
