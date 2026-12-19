output "backends" {
  value = docker_container.app[*].name
}

output "proxy" {
  value = docker_container.proxy.name
}
