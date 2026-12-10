# -----------------------------------------------------------------------------
# Userpass: for break-glass accounts and labs. Use OIDC for day-to-day access.
# -----------------------------------------------------------------------------
resource "vault_auth_backend" "userpass" {
  count = var.userpass.enabled ? 1 : 0

  namespace   = local.namespace
  type        = "userpass"
  path        = var.userpass.path
  description = "Username & password (break-glass)"
}

locals {
  userpass_users = var.userpass.enabled ? var.userpass.users : {}
}

resource "random_password" "userpass" {
  for_each = local.userpass_users

  length      = 24
  special     = true
  min_lower   = 2
  min_upper   = 2
  min_numeric = 2
  min_special = 2
}

# Creates the user with its initial password. data_json is ignored after
# creation so a password the user has changed is never overwritten.
resource "vault_generic_endpoint" "userpass_user" {
  for_each = local.userpass_users

  namespace            = local.namespace
  path                 = "auth/${vault_auth_backend.userpass[0].path}/users/${each.key}"
  ignore_absent_fields = true

  data_json = jsonencode({
    password       = random_password.userpass[each.key].result
    token_policies = each.value.policies
    token_ttl      = each.value.token_ttl
  })

  lifecycle {
    ignore_changes = [data_json]
  }
}

# Keeps the user's policies in sync without touching the password.
resource "vault_generic_endpoint" "userpass_policies" {
  for_each = local.userpass_users

  namespace      = local.namespace
  path           = "${vault_generic_endpoint.userpass_user[each.key].path}/policies"
  disable_read   = true
  disable_delete = true

  data_json = jsonencode({
    token_policies = each.value.policies
  })
}
