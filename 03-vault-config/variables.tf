variable "vault_addr" {
  description = "Vault address (output vault_addr of 01-hcp-platform)."
  type        = string
}

variable "vault_root_namespace" {
  description = "Top-level namespace on HCP Vault Dedicated."
  type        = string
  default     = "admin"
}

# -----------------------------------------------------------------------------
# Namespaces: one entry per namespace. The key is the namespace name.
# Use create_namespace = false to configure the "admin" namespace itself.
#
# Policies are loaded from, in order of precedence (last wins):
#   policies/_common/*.hcl  (if include_common_policies = true)
#   policies/<key>/*.hcl
#   the inline "policies" map
# -----------------------------------------------------------------------------
variable "namespaces" {
  description = "Namespaces to create/configure and what to enable in each one."
  type = map(object({
    create_namespace        = optional(bool, true)
    parent_namespace        = optional(string)
    custom_metadata         = optional(map(string), {})
    include_common_policies = optional(bool, true)
    policies                = optional(map(string), {})

    secrets_engines = optional(map(object({
      type                      = string
      description               = optional(string, "")
      options                   = optional(map(string), {})
      default_lease_ttl_seconds = optional(number)
      max_lease_ttl_seconds     = optional(number)
    })), {})

    userpass = optional(object({
      enabled = optional(bool, false)
      path    = optional(string, "userpass")
      users = optional(map(object({
        policies  = optional(list(string), ["default"])
        token_ttl = optional(string, "1h")
      })), {})
    }), {})

    oidc = optional(object({
      enabled                 = optional(bool, false)
      path                    = optional(string, "oidc")
      description             = optional(string, "OIDC - Microsoft Entra ID")
      tenant_id               = optional(string)
      discovery_url           = optional(string)
      client_id               = optional(string)
      default_role            = optional(string, "default")
      listing_visibility      = optional(string, "unauth")
      fetch_groups_from_graph = optional(bool, false)
      roles = optional(map(object({
        user_claim          = optional(string, "email")
        groups_claim        = optional(string, "groups")
        oidc_scopes         = optional(list(string), ["https://graph.microsoft.com/.default", "profile", "email"])
        bound_audiences     = optional(list(string))
        bound_claims        = optional(map(string), {})
        claim_mappings      = optional(map(string), {})
        token_policies      = optional(list(string), ["default"])
        token_ttl           = optional(number, 3600)
        token_max_ttl       = optional(number, 28800)
        extra_redirect_uris = optional(list(string), [])
      })), { default = {} })
      groups = optional(map(object({
        idp_group_id = string
        policies     = optional(list(string), [])
      })), {})
    }), {})

    jwt = optional(object({
      enabled            = optional(bool, false)
      path               = optional(string, "jwt")
      description        = optional(string, "JWT - workload identity")
      oidc_discovery_url = optional(string)
      bound_issuer       = optional(string)
      roles = optional(map(object({
        bound_audiences   = list(string)
        bound_claims      = optional(map(string), {})
        bound_claims_type = optional(string, "glob")
        user_claim        = optional(string, "sub")
        token_policies    = optional(list(string), ["default"])
        token_ttl         = optional(number, 1200)
        token_max_ttl     = optional(number, 3600)
      })), {})
    }), {})

    approle = optional(object({
      enabled = optional(bool, false)
      path    = optional(string, "approle")
      roles = optional(map(object({
        token_policies        = optional(list(string), ["default"])
        token_ttl             = optional(number, 1200)
        token_max_ttl         = optional(number, 3600)
        secret_id_ttl         = optional(number, 86400)
        secret_id_num_uses    = optional(number, 0)
        token_bound_cidrs     = optional(list(string), [])
        secret_id_bound_cidrs = optional(list(string), [])
      })), {})
    }), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for k, _ in var.namespaces : can(regex("^[a-zA-Z0-9][a-zA-Z0-9_-]*$", k))])
    error_message = "Namespace keys must be a single path segment: letters, digits, '-' and '_'."
  }
}

# -----------------------------------------------------------------------------
# OIDC client secrets: kept apart from var.namespaces because sensitive values
# cannot drive for_each. Pass them via TF_VAR_oidc_client_secret /
# TF_VAR_oidc_client_secrets or a secret workspace variable.
# -----------------------------------------------------------------------------
variable "oidc_client_secret" {
  description = "Default OIDC client secret, used by every namespace that has no entry in oidc_client_secrets."
  type        = string
  default     = null
  sensitive   = true
}

variable "oidc_client_secrets" {
  description = "Per-namespace OIDC client secrets: namespace key => secret."
  type        = map(string)
  default     = {}
  sensitive   = true
}
