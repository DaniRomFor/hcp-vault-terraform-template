data "azuread_client_config" "current" {}

data "azuread_application_published_app_ids" "well_known" {}

data "azuread_service_principal" "msgraph" {
  client_id = data.azuread_application_published_app_ids.well_known.result["MicrosoftGraph"]
}

locals {
  owners = length(var.owners) > 0 ? var.owners : [data.azuread_client_config.current.object_id]
  scopes = data.azuread_service_principal.msgraph.oauth2_permission_scope_ids
  roles  = data.azuread_service_principal.msgraph.app_role_ids
}

# -----------------------------------------------------------------------------
# App registration used by the Vault OIDC auth method (all namespaces)
# -----------------------------------------------------------------------------
resource "azuread_application" "vault" {
  display_name            = var.app_display_name
  owners                  = local.owners
  sign_in_audience        = "AzureADMyOrg"
  group_membership_claims = var.group_membership_claims

  web {
    redirect_uris = var.redirect_uris

    implicit_grant {
      access_token_issuance_enabled = false
      id_token_issuance_enabled     = false
    }
  }

  required_resource_access {
    resource_app_id = data.azuread_application_published_app_ids.well_known.result["MicrosoftGraph"]

    dynamic "resource_access" {
      for_each = ["openid", "profile", "email", "User.Read"]
      content {
        id   = local.scopes[resource_access.value]
        type = "Scope"
      }
    }

    dynamic "resource_access" {
      for_each = var.enable_graph_group_lookup ? ["GroupMember.Read.All"] : []
      content {
        id   = local.roles[resource_access.value]
        type = "Role"
      }
    }
  }

  optional_claims {
    id_token {
      name = "email"
    }
    id_token {
      name = "groups"
    }
  }
}

resource "azuread_service_principal" "vault" {
  client_id                    = azuread_application.vault.client_id
  owners                       = local.owners
  app_role_assignment_required = false
}

# Delegated permissions consent (openid, profile, email, User.Read).
resource "azuread_service_principal_delegated_permission_grant" "vault" {
  service_principal_object_id          = azuread_service_principal.vault.object_id
  resource_service_principal_object_id = data.azuread_service_principal.msgraph.object_id
  claim_values                         = ["openid", "profile", "email", "User.Read"]
}

# -----------------------------------------------------------------------------
# Client secret with automatic rotation
# -----------------------------------------------------------------------------
resource "time_rotating" "secret" {
  rotation_days = var.secret_rotation_days
}

resource "azuread_application_password" "vault" {
  application_id = azuread_application.vault.id
  display_name   = "vault-oidc"
  end_date       = timeadd(time_rotating.secret.id, "${var.secret_rotation_days * 24 + 720}h")

  rotate_when_changed = {
    rotation = time_rotating.secret.id
  }
}

# -----------------------------------------------------------------------------
# Optional security groups for Vault access
# -----------------------------------------------------------------------------
resource "azuread_group" "vault" {
  for_each = var.create_groups

  display_name     = each.key
  description      = each.value
  owners           = local.owners
  security_enabled = true
}
