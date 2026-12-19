variable "env" {
  type        = string
  description = "The environment's name: container, network and volume prefix, and APP_ENV."
}

variable "image" {
  type        = string
  description = "The application image, by digest."

  validation {
    condition     = can(regex("@sha256:[0-9a-f]{64}$", var.image))
    error_message = "The image must be pinned by digest (…@sha256:<64 hex>). A tag is a pointer somebody can move."
  }
}

variable "replicas" {
  type    = number
  default = 2
}

variable "edge_network" {
  type        = string
  description = "The front door's network, created by the edge root."
  default     = "catshop-edge"
}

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

variable "log_level" {
  type    = string
  default = "info"
}

variable "cats_per_page" {
  type    = number
  default = 3
}
