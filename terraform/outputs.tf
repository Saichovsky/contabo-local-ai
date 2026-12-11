# Terraform outputs. No secrets or credentials are exposed here.
# Terraform state may contain sensitive values (e.g. user_data with the SSH
# public key) and must be stored securely and never committed.

output "instance_id" {
  description = "Contabo instance ID."
  value       = contabo_instance.ollama.id
}

output "instance_name" {
  description = "Instance display name / hostname."
  value       = contabo_instance.ollama.name
}

output "vps_plan" {
  description = "Configured VPS plan (vps_type)."
  value       = var.vps_plan
}

output "location" {
  description = "Configured location / datacenter."
  value       = var.location
}

output "os_image" {
  description = "Configured OS image."
  value       = var.os_image
}

output "ssh_admin_user" {
  description = "Non-root administrative account with sudo access."
  value       = var.admin_username
}

output "ollama_bind_address" {
  description = "Ollama bind address (loopback only by default). Access via SSH tunnel or VPN, not the public internet."
  value       = var.ollama_host
}

output "ollama_models" {
  description = "Configured Ollama models (name:tag). Pulled explicitly via scripts/pull-models.sh."
  value       = var.ollama_models
}

output "ssh_access_hint" {
  description = "Reminder about SSH access restrictions."
  value       = "SSH is restricted to var.ssh_trusted_cidrs when provided. If no trusted CIDR is supplied, treat SSH access as a deployment prerequisite; do not open SSH broadly. Access Ollama only via SSH tunnel or VPN (loopback bind)."
}
