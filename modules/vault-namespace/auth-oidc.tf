# -----------------------------------------------------------------------------
# OIDC: human sign-in through Microsoft Entra ID (or any OIDC IdP).
# Authorization is driven by IdP groups -> Vault external groups -> policies.
# -----------------------------------------------------------------------------
locals {
  oidc_discovery_url = (
    var.oidc.discovery_url != null ? var.oidc.discovery_url :
    var.oidc.tenant_id != null ? "https://login.microsoftonline.com/${var.oidc.tenant_id}/v2.0" :
    null
  )

  # Register these same URIs in the IdP application (see 02-entra-id-app).
  oidc_redirect_uris = [
    "${var.vault_addr}/ui/vault/auth/${var.oidc.path}/oidc/callback",
    "${var.vault_addr}/ui/vault/auth/${var.oidc.path}/oidc/callback?namespace=${local.namespace_fq}",
    "http://localhost:8250/oidc/callback", # vault login -method=oidc (CLI)
  ]
}

resource "vault_jwt_auth_backend" "oidc" {
  count = var.oidc.enabled ? 1 : 0

  namespace          = local.namespace
  path               = var.oidc.path
  type               = "oidc"
  description        = var.oidc.description
  oidc_discovery_url = local.oidc_discovery_url
  oidc_client_id     = var.oidc.client_id
  oidc_client_secret = var.oidc_client_secret
  default_role       = var.oidc.default_role

  # Entra ID "groups overage": when a user is in more than 200 groups, the
  # token has no groups claim and Vault must read them from Microsoft Graph.
  # This needs the GroupMember.Read.All application permission (admin consent).
  provider_config = var.oidc.fetch_groups_from_graph ? { provider = "azure" } : null

  tune {
    listing_visibility = var.oidc.listing_visibility
    token_type         = "default-service"
  }
}

resource "vault_jwt_auth_backend_role" "oidc" {
  for_each = var.oidc.enabled ? var.oidc.roles : {}

  namespace       = local.namespace
  backend         = vault_jwt_auth_backend.oidc[0].path
  role_name       = each.key
  role_type       = "oidc"
  user_claim      = each.value.user_claim
  groups_claim    = each.value.groups_claim
  oidc_scopes     = each.value.oidc_scopes
  bound_audiences = coalesce(each.value.bound_audiences, [var.oidc.client_id])
  bound_claims    = length(each.value.bound_claims) > 0 ? each.value.bound_claims : null
  claim_mappings  = length(each.value.claim_mappings) > 0 ? each.value.claim_mappings : null
  token_policies  = each.value.token_policies
  token_ttl       = each.value.token_ttl
  token_max_ttl   = each.value.token_max_ttl

  allowed_redirect_uris = concat(local.oidc_redirect_uris, each.value.extra_redirect_uris)
}

# IdP group (Entra group Object ID) -> Vault external group -> policies
resource "vault_identity_group" "oidc" {
  for_each = var.oidc.enabled ? var.oidc.groups : {}

  namespace = local.namespace
  name      = each.key
  type      = "external"
  policies  = each.value.policies

  metadata = {
    source       = "oidc"
    idp_group_id = each.value.idp_group_id
  }
}

resource "vault_identity_group_alias" "oidc" {
  for_each = var.oidc.enabled ? var.oidc.groups : {}

  namespace      = local.namespace
  name           = each.value.idp_group_id
  mount_accessor = vault_jwt_auth_backend.oidc[0].accessor
  canonical_id   = vault_identity_group.oidc[each.key].id
}
