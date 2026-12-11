# Agent Instructions: Contabo Local AI VPS

## Goal

Generate a secure, maintainable Terraform project to provision a Contabo
Cloud VPS Plus 16 in an EU location, running AlmaLinux 10, with provider
backups disabled. Configure the instance to run Ollama and make selected
coding models available to authorized users.

Treat this as an infrastructure-code task. Do not create, modify, or destroy
live infrastructure unless the user explicitly asks for that in a separate
instruction and approves the Terraform plan.

## Unknown values and configuration

Use clearly named variables for values that are not yet known. Do not invent
account-specific identifiers, credentials, network ranges, or provider IDs.

Examples include:

- Contabo API client ID and client secret
- Contabo API username and password, if required by the selected provider
- Contabo customer or tenant identifiers, if required
- EU region or location identifier
- AlmaLinux 10 image or template identifier
- SSH public key
- Trusted SSH source CIDR(s), or VPN configuration
- Domain name, if a domain and TLS endpoint are later configured
- Model names and Ollama tags
- Optional reverse-proxy credentials or identity-provider configuration

Use Terraform variables, environment variables, or an appropriate secrets
manager for sensitive values. Never put real credentials in source code,
example files, command output, documentation, or committed `.tfvars` files.

Provide a `terraform.tfvars.example` containing only safe placeholders. Add
local `.tfvars` files, Terraform state, plans, private keys, and secret files
to `.gitignore`.

## Required infrastructure behavior

1. Use a supported Contabo Terraform provider or API integration. Pin Terraform
   and provider versions, and document any provider limitations or manual
   prerequisites.
2. Make the VPS plan, EU location, AlmaLinux 10 image, and backup setting
   explicit configuration inputs. Configure the requested Cloud VPS Plus 16
   plan and disable provider backups.
3. Do not silently substitute a different plan, OS, region, or backup setting
   when a requested option is unavailable. Stop and document the mismatch for
   user review.
4. Do not place secrets in Terraform outputs. Mark sensitive variables and
   outputs appropriately. Explain that Terraform state may contain sensitive
   values and must be stored securely.
5. Do not create unrequested storage, DNS, snapshots, public services, or
   paid add-ons.
6. Use cloud-init or an equivalent repeatable bootstrap mechanism. Keep the
   bootstrap idempotent where practical and make failures visible in logs.

## Host hardening

Configure and document the following:

- Create or use a non-root administrative account with sudo access.
- Install the user's supplied SSH public key.
- Disable SSH password authentication and direct root login.
- Restrict SSH at the cloud firewall and host firewall to the supplied trusted
  CIDR(s), when provided. Do not invent an allowlist. If no trusted CIDR or
  VPN design is supplied, call this out as a deployment prerequisite rather
  than opening SSH broadly by default.
- Enable the host firewall and expose only ports required for the chosen
  access design. Do not expose Ollama's API port publicly.
- Apply security updates and enable a documented update policy.
- Use SELinux in enforcing mode unless a documented incompatibility requires
  otherwise. Do not disable it merely to make installation easier.
- Configure sensible logging and time synchronization.
- Avoid installing unrelated services or leaving temporary bootstrap access
  enabled.

## Ollama and model service

- Install Ollama using its official, documented installation method. Pin or
  otherwise document the installation version when feasible.
- Configure Ollama to listen on loopback only (`127.0.0.1`) by default.
  Do not bind the Ollama API to `0.0.0.0` or a public interface.
- Run Ollama as a dedicated, unprivileged service account with only the
  permissions it needs. Use systemd to manage the service and enable it at
  boot.
- Make model downloads an explicit, repeatable step. Put model names and tags
  in a configurable list; do not invent a claim that a model is the universally
  “best” coding model.
- Provide a separate script or documented command for pulling models. It must
  be safe to rerun and should report failures clearly.
- Do not download models automatically during Terraform planning. If model
  pulls are done during first boot, document the time, disk, network, and
  failure implications and provide a way to retry them.
- Document that CPU-only inference may be slower than GPU inference and that
  system RAM is not a substitute for GPU VRAM.
- Avoid starting all selected models simultaneously unless the resource
  requirements have been evaluated.

## Authorized access

The Ollama API is powerful and must not be available to unauthenticated
internet clients.

Preferred access order:

1. Keep Ollama on loopback and access it through an SSH tunnel for initial
   setup or occasional use.
2. For regular remote use, use a VPN such as WireGuard and allow access only
   over the VPN interface.
3. If a public HTTPS endpoint is explicitly requested later, put it behind a
   maintained reverse proxy with TLS and strong authentication. Require
   explicit user approval before exposing it publicly.

Do not rely on an obscure port, IP allowlisting alone, or the fact that a URL
is difficult to guess as authentication. Do not publish API credentials in
client-side configuration, source control, Terraform outputs, or logs.

## Repository deliverables

Generate a repository with this baseline structure, adjusting only when
necessary and documenting the reason:

    README.md
    .gitignore
    terraform/
      versions.tf
      providers.tf
      variables.tf
      main.tf
      outputs.tf
      terraform.tfvars.example
    cloud-init/
      user-data.yaml
    scripts/
      install-ollama.sh
      pull-models.sh
    systemd/
      ollama.service
      ollama.env.example

Keep the provider resources and cloud-init inputs consistent. Avoid duplicating
configuration in multiple places when it can be passed through variables.

## Validation and workflow

Before presenting the result:

1. Inspect the repository and preserve unrelated user files.
2. Run formatting and validation commands where available, including
   `terraform fmt -check` and `terraform validate`. If provider credentials
   are required for validation, say so; do not request or fabricate them.
3. Check that no secrets, private keys, or real credentials were added.
4. Check that SSH password login and root login are disabled.
5. Check that no rule exposes Ollama's API port to the public internet.
6. Check that provider backups are explicitly disabled.
7. Check that the configured plan, OS, and region are variables or verified
   provider identifiers, not guessed values.
8. Summarize generated files, assumptions, and any unresolved prerequisites.

Do not run `terraform apply`, destroy resources, change DNS, or make other
paid or externally visible changes without the user's explicit approval.
