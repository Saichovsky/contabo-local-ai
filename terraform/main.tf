# Contabo Cloud VPS Plus 16 running AlmaLinux 10 with Ollama.
#
# Resource attribute names follow the contabo/contabo provider schema
# (product_id, region, image_id). The exact product/region/image identifiers
# must be confirmed against the provider docs; they are variables, not guessed.

# Locally rendered cloud-init user data with variables interpolated.
# ssh_trusted_cidrs is joined to a space-separated string for the shell script.
locals {
  ssh_trusted_cidrs_str = join(" ", var.ssh_trusted_cidrs)

  # Models config written to the instance as "name tag" per line.
  ollama_models_conf = join("\n", [for m in var.ollama_models : "${m.name} ${m.tag}"])

  # When Tailscale is enabled, Ollama binds 0.0.0.0 so it is reachable over the
  # tailnet interface; the host firewall restricts 11434 to the Tailscale
  # subnet only. Otherwise it stays on loopback.
  ollama_bind = var.enable_tailscale ? "0.0.0.0:11434" : var.ollama_host

  user_data = templatefile("${path.module}/../cloud-init/user-data.yaml", {
    admin_username     = var.admin_username
    ssh_public_key     = var.ssh_public_key
    ssh_trusted_cidrs  = local.ssh_trusted_cidrs_str
    ollama_bind        = local.ollama_bind
    instance_name      = var.instance_name
    enable_tailscale   = var.enable_tailscale
    tailscale_auth_key = var.tailscale_auth_key
    tailscale_subnet   = var.tailscale_subnet
    ollama_models_conf = local.ollama_models_conf
  })
}

resource "contabo_instance" "ollama" {
  # display_name is the customer-chosen instance name; `name` is computed by
  # the provider and is not configurable.
  display_name = var.instance_name
  product_id   = var.vps_plan
  region       = var.location
  image_id     = var.os_image

  # cloud-init bootstrap: host hardening + Ollama install (loopback only).
  # The SSH public key is installed into the admin account's authorized_keys
  # by cloud-init (the ssh_keys attribute expects key IDs, not raw keys).
  user_data = local.user_data

  # NOTE: the contabo/contabo instance resource exposes no `backups` toggle,
  # and no backup add-on is requested here, so provider backups are not
  # provisioned by this configuration. Verify backup status in the Contabo
  # control panel; see providers.tf and README.md for this limitation.
}
