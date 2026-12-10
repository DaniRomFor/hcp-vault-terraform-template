# -----------------------------------------------------------------------------
# Namespace
# -----------------------------------------------------------------------------
resource "vault_namespace" "this" {
  count = var.create_namespace ? 1 : 0

  namespace       = var.parent_namespace
  path            = var.name
  custom_metadata = var.custom_metadata
}

locals {
  # Namespace for every resource below, relative to the provider namespace.
  # null = the provider namespace itself (e.g. "admin").
  namespace = var.create_namespace ? vault_namespace.this[0].path_fq : var.parent_namespace

  # Fully qualified path, e.g. "admin/team-a". Used in OIDC redirect URIs.
  namespace_fq = join("/", compact([var.vault_root_namespace, local.namespace == null ? "" : local.namespace]))
}

# -----------------------------------------------------------------------------
# ACL policies
# -----------------------------------------------------------------------------
resource "vault_policy" "this" {
  for_each = var.policies

  namespace = local.namespace
  name      = each.key
  policy    = each.value
}

# -----------------------------------------------------------------------------
# Secrets engines
# -----------------------------------------------------------------------------
resource "vault_mount" "this" {
  for_each = var.secrets_engines

  namespace                 = local.namespace
  path                      = each.key
  type                      = each.value.type
  description               = each.value.description
  options                   = length(each.value.options) > 0 ? each.value.options : null
  default_lease_ttl_seconds = each.value.default_lease_ttl_seconds
  max_lease_ttl_seconds     = each.value.max_lease_ttl_seconds
}
