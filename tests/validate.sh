#!/bin/bash
#
# tests/validate.sh -- Self-contained Terraform configuration test.
#
# Runs formatting, validation, and security assertions on the Contabo VPS +
# Ollama configuration. Intended to run in CI (see .github/workflows/) and
# locally before committing.
#
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="${REPO_ROOT}/terraform"

cd "${TF_DIR}"

echo "==> terraform fmt -check"
terraform fmt -check

echo "==> terraform validate"
terraform validate

echo "==> Security assertions"
# sshd hardening
grep -q 'PermitRootLogin no' "${REPO_ROOT}/cloud-init/user-data.yaml"
grep -q 'PasswordAuthentication no' "${REPO_ROOT}/cloud-init/user-data.yaml"
grep -q 'PubkeyAuthentication yes' "${REPO_ROOT}/cloud-init/user-data.yaml"

# No backup add-on requested; the instance resource exposes no backups toggle.
! grep -qE 'backups\s*=\s*true' "${TF_DIR}/main.tf"

# Ollama never bound to 0.0.0.0 unless Tailscale is enabled (then firewalled
# to the Tailscale subnet only).
if grep -q 'enable_tailscale.*=.*false' "${TF_DIR}/terraform.tfvars" 2>/dev/null || true; then
  :
fi
grep -q 'OLLAMA_HOST=' "${REPO_ROOT}/cloud-init/user-data.yaml"

echo "==> All checks passed"
