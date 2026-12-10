# -----------------------------------------------------------------------------
# JWT: workload identity (HCP Terraform dynamic credentials, GitHub Actions,
# GitLab CI, Kubernetes service account tokens, ...). No long-lived secrets.
# -----------------------------------------------------------------------------
resource "vault_jwt_auth_backend" "jwt" {
  count = var.jwt.enabled ? 1 : 0

  namespace          = local.namespace
  path               = var.jwt.path
  type               = "jwt"
  description        = var.jwt.description
  oidc_discovery_url = var.jwt.oidc_discovery_url
  bound_issuer       = var.jwt.bound_issuer
}

resource "vault_jwt_auth_backend_role" "jwt" {
  for_each = var.jwt.enabled ? var.jwt.roles : {}

  namespace         = local.namespace
  backend           = vault_jwt_auth_backend.jwt[0].path
  role_name         = each.key
  role_type         = "jwt"
  user_claim        = each.value.user_claim
  bound_audiences   = each.value.bound_audiences
  bound_claims      = length(each.value.bound_claims) > 0 ? each.value.bound_claims : null
  bound_claims_type = each.value.bound_claims_type
  token_policies    = each.value.token_policies
  token_ttl         = each.value.token_ttl
  token_max_ttl     = each.value.token_max_ttl
}
