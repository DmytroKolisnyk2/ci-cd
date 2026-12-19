output "url" {
  description = "Where the stack answers. Everything that probes it reads this, never a hard-coded port."
  value       = var.public_url != "" ? trimsuffix(var.public_url, "/") : "http://${var.bind_ip}:${var.port}"
}

output "backends" {
  description = "The names in the proxy's pool."
  value       = docker_container.web[*].name
}

# The rendered pool, so a change to replicas shows up in the plan as a diff of
# these lines.
output "upstream" {
  description = "The upstream block as the proxy received it."
  value       = regex("(?s)upstream web \\{.*?\\n\\}", local.proxy_conf)
}
