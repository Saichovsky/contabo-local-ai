#!/bin/bash
#
# pull-models.sh -- Explicit, repeatable step to pull configured Ollama models.
#
# Model downloads are NOT done during Terraform planning or first boot. Run
# this script explicitly after the instance is up. It is safe to rerun and
# reports failures clearly.
#
# Usage:
#   ./scripts/pull-models.sh [name:tag] [name:tag] ...
# With no arguments, reads models from /etc/contabo-ollama-models.conf
# (one "name tag" per line).
#
set -uo pipefail

MODELS_CONF="/etc/contabo-ollama-models.conf"
OLLAMA_HOST="${OLLAMA_HOST:-127.0.0.1:11434}"
export OLLAMA_HOST

failures=0

pull_one() {
  local spec="$1"   # name:tag
  echo "==> Pulling ${spec} ..."
  if ollama pull "${spec}"; then
    echo "==> OK: ${spec} pulled successfully."
  else
    echo "!! FAILED to pull ${spec}" >&2
    failures=$((failures + 1))
  fi
}

if [[ $# -gt 0 ]]; then
  for spec in "$@"; do
    pull_one "${spec}"
  done
else
  if [[ ! -f "${MODELS_CONF}" ]]; then
    echo "!! No models file at ${MODELS_CONF} and no models supplied on the command line." >&2
    echo "   Supply models as arguments: $0 codellama:7b-instruct deepseek-coder:6.7b-instruct" >&2
    exit 2
  fi
  while read -r name tag || [[ -n "${name}" ]]; do
    [[ -z "${name}" || "${name}" == \#* ]] && continue
    pull_one "${name}:${tag}"
  done < "${MODELS_CONF}"
fi

if [[ ${failures} -gt 0 ]]; then
  echo "!! ${failures} model(s) failed to pull." >&2
  exit 1
fi

echo "==> All requested models pulled."
