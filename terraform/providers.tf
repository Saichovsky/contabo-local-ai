# Contabo Cloud provider.
#
# Authentication is read from the provider block below, which sources sensitive
# values from variables. Provide them via terraform.tfvars (gitignored) or
# environment variables. Never commit real credentials.
#
#   export TF_VAR_contabo_oauth2_client_id=...
#   export TF_VAR_contabo_oauth2_client_secret=...
#   export TF_VAR_contabo_oauth2_user=...
#   export TF_VAR_contabo_oauth2_pass=...
#
# Provider limitations / manual prerequisites:
# - The contabo/contabo provider manages Cloud VPS, VDS and Object Storage.
# - The instance resource exposes NO backups toggle, and this configuration
#   requests no backup add-on, so provider backups are not provisioned here.
#   Verify/disable backups in the Contabo control panel (documented
#   limitation; see README.md).
# - DNS, snapshots and backups are NOT created by this configuration
#   (see AGENTS.md).
# - The exact plan (product_id), location (region) and AlmaLinux 10 image
#   (image_id) identifiers are provider-specific. Set them via variables and
#   confirm against the Contabo provider docs before applying; Terraform will
#   not silently substitute a different plan, OS or region.

provider "contabo" {
  oauth2_client_id     = var.contabo_oauth2_client_id
  oauth2_client_secret = var.contabo_oauth2_client_secret
  oauth2_user          = var.contabo_oauth2_user
  oauth2_pass          = var.contabo_oauth2_pass
}
