# Input variables for the Contabo VPS + Ollama provisioning.
#
# Copy terraform.tfvars.example to terraform.tfvars and fill in your values.
# terraform.tfvars is gitignored and must never contain real credentials in this
# repository. Sensitive values can alternatively be supplied as TF_VAR_*
# environment variables.

variable "contabo_oauth2_client_id" {
  description = "Contabo OAuth2 client ID (API credentials)."
  type        = string
  sensitive   = true
}

variable "contabo_oauth2_client_secret" {
  description = "Contabo OAuth2 client secret (API credentials)."
  type        = string
  sensitive   = true
}

variable "contabo_oauth2_user" {
  description = "Contabo API username / OAuth2 user."
  type        = string
  sensitive   = true
}

variable "contabo_oauth2_pass" {
  description = "Contabo API password / OAuth2 pass."
  type        = string
  sensitive   = true
}

variable "instance_name" {
  description = "Hostname / display name for the VPS instance."
  type        = string
  default     = "contabo-ollama"
}

variable "vps_plan" {
  description = "Contabo VPS plan identifier (vps_type). Use the Cloud VPS Plus 16 plan ID. Confirm the exact identifier against the contabo/contabo provider docs; it is not guessed here."
  type        = string
  default     = "cloud_vps_plus_16"
}

variable "location" {
  description = "Contabo datacenter/location identifier for an EU location. Confirm the exact code against the contabo/contabo provider docs."
  type        = string
  default     = "eu"
}

variable "os_image" {
  description = "AlmaLinux 10 image identifier (image_id). Confirm the exact identifier against the contabo/contabo provider docs; it is not guessed here."
  type        = string
  default     = "almalinux-10-x86_64"
}

variable "enable_tailscale" {
  description = "Install and bring up Tailscale so Ollama is reachable over the tailnet. SSH remains for server administration only; normal service access is over Tailscale."
  type        = bool
  default     = true
}

variable "tailscale_auth_key" {
  description = "Tailscale auth key used to join the node to your tailnet (preferably a reusable or ephemeral auth key). Sensitive."
  type        = string
  sensitive   = true
}

variable "tailscale_subnet" {
  description = "Tailscale subnet allowed to reach Ollama (CGNAT range). The host firewall only opens Ollama's port to this subnet."
  type        = string
  default     = "100.64.0.0/10"
}

variable "ssh_public_key" {
  description = "SSH public key to install for the administrative account."
  type        = string
  sensitive   = true
}

variable "ssh_trusted_cidrs" {
  description = "List of trusted CIDRs allowed to reach SSH. SSH is restricted to these at host and cloud firewall. Do not invent an allowlist; leave empty to call out SSH access as a deployment prerequisite rather than opening SSH broadly."
  type        = list(string)
  default     = []
}

variable "admin_username" {
  description = "Name of the non-root administrative account with sudo access."
  type        = string
  default     = "aiops"
}

variable "ollama_host" {
  description = "Ollama bind address. Defaults to loopback only; do not bind to 0.0.0.0 or a public interface."
  type        = string
  default     = "127.0.0.1:11434"
}

variable "ollama_models" {
  description = "List of models to make available. Each entry has name and tag. Downloads are an explicit, repeatable step via scripts/pull-models.sh; models are not pulled during Terraform planning."
  type = list(object({
    name = string
    tag  = string
  }))
  default = [
    { name = "codellama", tag = "7b-instruct" },
    { name = "deepseek-coder", tag = "6.7b-instruct" },
  ]
}

variable "domain" {
  description = "Optional domain name, only if a public HTTPS reverse-proxy endpoint is later configured and explicitly approved."
  type        = string
  default     = ""
  nullable    = true
}
