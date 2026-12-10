locals {
  policy_dir = "${path.module}/policies"

  common_policies = {
    for f in fileset("${local.policy_dir}/_common", "*.hcl") :
    trimsuffix(f, ".hcl") => file("${local.policy_dir}/_common/${f}")
  }

  namespace_policies = {
    for ns, cfg in var.namespaces : ns => merge(
      cfg.include_common_policies ? local.common_policies : {},
      {
        for f in fileset("${local.policy_dir}/${ns}", "*.hcl") :
        trimsuffix(f, ".hcl") => file("${local.policy_dir}/${ns}/${f}")
      },
      cfg.policies,
    )
  }
}

module "namespace" {
  source   = "../modules/vault-namespace"
  for_each = var.namespaces

  name                 = each.key
  create_namespace     = each.value.create_namespace
  parent_namespace     = each.value.parent_namespace
  custom_metadata      = each.value.custom_metadata
  vault_addr           = var.vault_addr
  vault_root_namespace = var.vault_root_namespace

  policies        = local.namespace_policies[each.key]
  secrets_engines = each.value.secrets_engines
  userpass        = each.value.userpass
  oidc            = each.value.oidc
  jwt             = each.value.jwt
  approle         = each.value.approle

  oidc_client_secret = lookup(var.oidc_client_secrets, each.key, var.oidc_client_secret)
}

# -----------------------------------------------------------------------------
# Nested namespaces: a namespace inside another one created above needs its
# own module block, so Terraform creates the parent first. Example:
#
# module "team_a_dev" {
#   source               = "../modules/vault-namespace"
#   name                 = "dev"
#   parent_namespace     = module.namespace["team-a"].namespace
#   vault_addr           = var.vault_addr
#   vault_root_namespace = var.vault_root_namespace
#   secrets_engines      = { secret = { type = "kv", options = { version = "2" } } }
# }
# -----------------------------------------------------------------------------
