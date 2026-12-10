# -----------------------------------------------------------------------------
# AppRole: for applications/pipelines that cannot use workload identity.
# Secret IDs are NOT generated here (they would end up in the state); issue
# them through a trusted orchestrator (response wrapping) instead.
# -----------------------------------------------------------------------------
resource "vault_auth_backend" "approle" {
  count = var.approle.enabled ? 1 : 0

  namespace   = local.namespace
  type        = "approle"
  path        = var.approle.path
  description = "AppRole (machine identities)"
}

resource "vault_approle_auth_backend_role" "this" {
  for_each = var.approle.enabled ? var.approle.roles : {}

  namespace             = local.namespace
  backend               = vault_auth_backend.approle[0].path
  role_name             = each.key
  token_policies        = each.value.token_policies
  token_ttl             = each.value.token_ttl
  token_max_ttl         = each.value.token_max_ttl
  secret_id_ttl         = each.value.secret_id_ttl
  secret_id_num_uses    = each.value.secret_id_num_uses
  token_bound_cidrs     = each.value.token_bound_cidrs
  secret_id_bound_cidrs = each.value.secret_id_bound_cidrs
}
