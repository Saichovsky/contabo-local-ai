# Contabo Local AI — VPS + Ollama

Terraform project to provision a **Contabo Cloud VPS Plus 16** in an **EU
location** running **AlmaLinux 10** with provider backups disabled, hardened at
the host level, and running **Ollama** reachable over **Tailscale** (tailnet)
for authorized users. **SSH is for server administration only** — normal
service access to Ollama is over Tailscale, not over SSH and not over the
public internet.

## Repository structure

```
README.md
.gitignore
terraform/
  versions.tf          # Terraform + provider version pins
  providers.tf         # contabo/contabo provider config
  variables.tf         # Input variables (all secrets sensitive)
  main.tf              # contabo_instance + cloud-init bootstrap
  outputs.tf           # Non-secret outputs only
  terraform.tfvars.example   # Safe placeholders only
cloud-init/
  user-data.yaml       # First-boot bootstrap (hardening + Ollama install)
scripts/
  install-ollama.sh    # Official Ollama installer (rerunnable)
  pull-models.sh       # Explicit, repeatable model pulls
systemd/
  ollama.service       # Reference systemd unit (official installer writes live unit)
  ollama.env.example   # OLLAMA_HOST template (loopback only)
```

## Prerequisites (do not invent values)

The following must be supplied by you before `terraform apply`. None are in
source control.

- Contabo API OAuth2 credentials: `contabo_oauth2_client_id`,
  `contabo_oauth2_client_secret`, `contabo_oauth2_user`, `contabo_oauth2_pass`.
- An SSH public key (`ssh_public_key`) for the non-root admin account.
- Trusted SSH source CIDR(s) (`ssh_trusted_cidrs`). If you do not supply one,
  SSH access is a deployment prerequisite — SSH is **not** opened broadly by
  default.
- A Tailscale auth key (`tailscale_auth_key`, sensitive) used to join the node
  to your tailnet. Ollama is then reachable over the tailnet; generate an auth
  key in the Tailscale admin console (preferably a reusable or ephemeral key).
- The exact Contabo provider identifiers for your choice of plan, EU location
  and AlmaLinux 10 template: `vps_plan`, `location`, `os_image`. These are
  variables with defaults that are placeholders — confirm them against the
  [contabo/contabo provider docs](https://registry.terraform.io/providers/contabo/contabo/latest).
  Terraform will **not** silently substitute a different plan, OS or region;
  a mismatch is surfaced for review.

## Provider / version pins

- Terraform: `>= 1.5.0, < 2.0.0` (`terraform/versions.tf`)
- Provider: `contabo/contabo`, `~> 0.1` (`terraform/versions.tf`)

Provider limitations / manual prerequisites:
- The `contabo/contabo` provider manages Cloud VPS, VDS and Object Storage.
- **No** DNS, snapshots, backups or public services are created (none
  requested). The contabo/contabo instance resource exposes no `backups`
  toggle, and this configuration requests no backup add-on, so provider
  backups are not provisioned here. Verify/disable backup status in the
  Contabo control panel (documented provider limitation).
- `terraform validate` requires the provider to be installable; it may need
  network access or credentials. Do not fabricate credentials.

## Usage

```bash
cd terraform

# 1. Copy the example and fill in your values (never commit terraform.tfvars)
cp terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars with your Contabo credentials, SSH key and CIDRs

# 2. Format check
terraform fmt -check

# 3. Initialize (installs the contabo/contabo provider)
terraform init

# 4. Validate
terraform validate

# 5. Review the plan (no infrastructure is created)
terraform plan

# 6. Apply (creates the VPS) -- requires your explicit approval
terraform apply
```

`terraform.tfvars`, `*.tfstate`, plans and `.terraform/` are gitignored and
must not be committed. Terraform state **may contain sensitive values** (the
bootstrap user-data embeds your SSH public key) and must be stored securely.

## What the bootstrap does (cloud-init, first boot)

Runs as root via `/usr/local/bin/contabo-ollama-bootstrap.sh`, logged to
`/var/log/contabo-ollama-bootstrap.log` and cloud-init output:

1. Sets the hostname.
2. Creates a non-root administrative account (`admin_username`, default
   `aiops`) with passwordless `sudo` (wheel) and installs your SSH public key.
   The admin account password is locked (no password login).
3. **sshd hardening:** `PermitRootLogin no`, `PasswordAuthentication no`,
   `PubkeyAuthentication yes`, `AllowUsers <admin>`. Direct root login and
   password auth are disabled.
4. **Host firewall (firewalld):** SSH (`22/tcp`) is allowed **only** from the
   supplied `ssh_trusted_cidrs`. If no CIDRs are supplied, SSH is not opened
   through the firewall at all. Ollama's API port (11434) is **never** exposed
   publicly.
5. **SELinux:** set to `enforcing`.
6. **Security updates:** `dnf -y update` runs, then `dnf-automatic.timer` is
   enabled to auto-apply security updates (documented update policy).
7. **Time sync:** `chronyd` enabled. **Logging:** `rsyslog` enabled.
8. **Ollama:** installed via the official installer
   (`curl -fsSL https://ollama.com/install.sh | sh`). It runs as the dedicated
   `ollama` service account under systemd, enabled at boot, bound to
   `OLLAMA_HOST` (default `127.0.0.1:11434`, loopback only). Model pulls are
   **not** performed during first boot.

## Ollama access (authorized users only)

When Tailscale is enabled (the default), Ollama binds `0.0.0.0:11434` so it is
reachable over the tailnet, but the host firewall only opens port 11434 to the
Tailscale subnet (`100.64.0.0/10` by default) — never to the public internet.
When Tailscale is disabled, Ollama binds loopback only (`127.0.0.1:11434`).
It is **not** available to unauthenticated internet clients.

Preferred access order:

1. **Tailscale** (regular service access for coding agents): once the node is
   joined to your tailnet via `var.tailscale_auth_key`, reach Ollama at its
   Tailscale IP (`tailscale ip` on the instance), e.g.
   `curl http://<tailscale-ip>:11434/api/tags`. Configure your coding agent's
   Ollama host/base URL to that address.
2. **SSH tunnel** (initial setup / administration only):
   `ssh -L 11434:127.0.0.1:11434 aiops@<instance-ip>` then
   `curl http://127.0.0.1:11434/api/tags` locally. SSH is for server
   administration, not normal service access.

Never rely on an obscure port, IP allowlisting alone, or an unguessable URL as
authentication. Tailnet membership (via the Tailscale auth key) is the access
control. Never publish API credentials in client config, source control,
Terraform outputs or logs.

## Models and weekly refresh

Model names/tags live in `var.ollama_models` (defaults: `codellama:7b-instruct`,
`deepseek-coder:6.7b-instruct`). These are configurable — no claim is made that
any model is the universally "best" coding model.

Model downloads are an explicit, repeatable step (they are not pulled during
Terraform planning or first boot):

```bash
# on the instance, as the admin user
sudo scripts/pull-models.sh codellama:7b-instruct deepseek-coder:6.7b-instruct
```

A `ollama-pull-models.timer` systemd timer refreshes the configured models
**weekly** (`OnCalendar=weekly`, persistent) and is enabled at bootstrap. It is
safe to rerun and reports failures via `systemctl status
ollama-pull-models.service` / the journal. Trigger a manual refresh with
`sudo systemctl start ollama-pull-models.service`.

CPU-only inference may be slower than GPU inference; system RAM is not a
substitute for GPU VRAM. Do not start all selected models simultaneously unless
resource requirements have been evaluated.

## Outputs

All outputs are non-secret: instance id/name, plan, location, OS image,
admin user, Ollama bind address, model list, and an SSH access hint. No
credentials or SSH keys are output.

## Validation checklist

- `terraform fmt -check` — run before presenting.
- `terraform validate` — run before presenting (provider install permitting).
- No secrets, private keys or real credentials in committed files.
- `PermitRootLogin no` and `PasswordAuthentication no` in sshd config.
- No firewall rule exposes Ollama's API port (11434) publicly; when Tailscale
  is enabled, 11434 is open only to `var.tailscale_subnet` (100.64.0.0/10).
- No backup add-on is requested; the provider's instance resource exposes no
  `backups` toggle, so backups are not provisioned by this config (verify in
  the Contabo control panel).
- Plan, OS and region are variables / verified provider identifiers, not
  guessed values.
- `ollama-pull-models.timer` is enabled for weekly model refresh; `systemd/
  ollama.service` runs Ollama as the dedicated `ollama` user.

## Assumptions & unresolved items

- Exact `vps_plan`, `location` and `os_image` identifiers for the contabo/
  contabo provider must be confirmed against the provider docs; defaults are
  placeholders.
- If a trusted SSH CIDR is not supplied, SSH access is a deployment
  prerequisite (not opened broadly).
- The live systemd unit is written by the official Ollama installer;
  `systemd/ollama.service` is a reference copy. `systemd/ollama.env.example`
  provides the `OLLAMA_HOST` template applied via `/etc/ollama/env`.
