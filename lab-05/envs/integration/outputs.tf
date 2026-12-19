output "url" {
  value = "${var.public_url != "" ? trimsuffix(var.public_url, "/") : "http://127.0.0.1:8080"}/integration"
}

output "backends" {
  value = module.stack.backends
}

# What /ready will report as "config". Derived from two secrets, so Terraform
# refuses to print it until told it is safe: it is a truncated sha256, which
# says whether two values are equal and nothing about what they are.
output "config_hash" {
  value = nonsensitive(substr(sha256(jsonencode(local.fingerprint)), 0, 16))
}
