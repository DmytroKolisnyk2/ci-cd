output "url" {
  value = var.public_url != "" ? trimsuffix(var.public_url, "/") : "http://${var.bind_ip}:${var.port}"
}

output "network" {
  description = "The network each environment's proxy joins."
  value       = docker_network.edge.name
}
