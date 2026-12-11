#!/bin/bash
#
# install-ollama.sh -- Install Ollama on the provisioned AlmaLinux 10 VPS.
#
# Uses Ollama's official installation method. Configures Ollama to listen on
# loopback only (127.0.0.1:11434) and runs it as the dedicated 'ollama'
# service account under systemd, enabled at boot.
#
# Safe to rerun. Model pulls are NOT performed here -- use pull-models.sh.
#
# Intended to be run by cloud-init on first boot, but can be run manually for
# reinstallation or repair.

set -euo pipefail

OLLAMA_HOST="${OLLAMA_HOST:-127.0.0.1:11434}"

echo "==> Installing Ollama (official method) ..."
curl -fsSL https://ollama.com/install.sh | sh

echo "==> Configuring Ollama to listen on ${OLLAMA_HOST} ..."
mkdir -p /etc/ollama
echo "OLLAMA_HOST=${OLLAMA_HOST}" > /etc/ollama/env

mkdir -p /etc/systemd/system/ollama.service.d
cat > /etc/systemd/system/ollama.service.d/env.conf <<'EOF'
[Service]
EnvironmentFile=-/etc/ollama/env
EOF

systemctl daemon-reload
systemctl enable ollama
systemctl restart ollama

echo "==> Ollama installed and enabled at ${OLLAMA_HOST} (loopback only)."
echo "==> Pull models explicitly with: scripts/pull-models.sh"
