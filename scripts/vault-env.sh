#!/usr/bin/env bash
# Exports the variables needed to run 03-vault-config (and the vault CLI)
# from the outputs of 01-hcp-platform.
#
# Usage (from the repo root):   source scripts/vault-env.sh
#
# Optional: export OIDC client secret from 02-entra-id-app as well:
#           WITH_ENTRA=1 source scripts/vault-env.sh

_repo_root="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)"
_platform="${_repo_root}/01-hcp-platform"

VAULT_ADDR="$(terraform -chdir="${_platform}" output -raw vault_addr)" || return 1
VAULT_NAMESPACE="$(terraform -chdir="${_platform}" output -raw vault_root_namespace)" || return 1
VAULT_TOKEN="$(terraform -chdir="${_platform}" output -raw bootstrap_admin_token)" || return 1
export VAULT_ADDR VAULT_NAMESPACE VAULT_TOKEN

export TF_VAR_vault_addr="${VAULT_ADDR}"
export TF_VAR_vault_root_namespace="${VAULT_NAMESPACE}"

if [[ "${WITH_ENTRA:-0}" == "1" ]]; then
  TF_VAR_oidc_client_secret="$(terraform -chdir="${_repo_root}/02-entra-id-app" output -raw client_secret)" || return 1
  export TF_VAR_oidc_client_secret
fi

echo "VAULT_ADDR=${VAULT_ADDR}"
echo "VAULT_NAMESPACE=${VAULT_NAMESPACE}"
echo "VAULT_TOKEN=<bootstrap admin token, valid 6h>"
[[ "${WITH_ENTRA:-0}" == "1" ]] && echo "TF_VAR_oidc_client_secret=<set>"
unset _repo_root _platform
