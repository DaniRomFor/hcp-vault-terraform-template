# The token always comes from the environment, never from tfvars:
#   - first run:  VAULT_TOKEN = bootstrap admin token from 01-hcp-platform
#                 (source ../scripts/vault-env.sh)
#   - afterwards: HCP Terraform dynamic credentials (TFC_VAULT_PROVIDER_AUTH=true,
#                 TFC_VAULT_ADDR, TFC_VAULT_NAMESPACE=admin, TFC_VAULT_RUN_ROLE)
#                 using the JWT role created in the "admin" namespace.
#
# HCP Vault Dedicated has no access to the root namespace: everything lives in
# "admin" and its children.
provider "vault" {
  address   = var.vault_addr
  namespace = var.vault_root_namespace
}
