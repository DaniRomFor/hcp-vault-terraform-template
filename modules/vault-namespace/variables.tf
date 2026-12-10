# -----------------------------------------------------------------------------
# Namespace
# -----------------------------------------------------------------------------
variable "name" {
  description = "Namespace name (single path segment), created under parent_namespace."
  type        = string
}

variable "create_namespace" {
  description = "true = create the namespace. false = configure the namespace the provider points at (or parent_namespace), e.g. the HCP \"admin\" namespace itself."
  type        = bool
  default     = true
}

variable "parent_namespace" {
  description = "Parent namespace, relative to the provider namespace. null = the provider namespace (\"admin\" on HCP). Use it for nested namespaces."
  type        = string
  default     = null
}

variable "custom_metadata" {
  description = "Custom metadata for the namespace (owner, cost center, ...)."
  type        = map(string)
  default     = {}
}

variable "vault_addr" {
  description = "Vault address, used to build the OIDC redirect URIs."
  type        = string
}

variable "vault_root_namespace" {
  description = "Provider namespace (\"admin\" on HCP Vault Dedicated). Used to build fully qualified namespace paths."
  type        = string
  default     = "admin"
}

# -----------------------------------------------------------------------------
# Policies
# -----------------------------------------------------------------------------
variable "policies" {
  description = "ACL policies to create in the namespace: name => HCL document."
  type        = map(string)
  default     = {}
}

# -----------------------------------------------------------------------------
# Secrets engines
# -----------------------------------------------------------------------------
variable "secrets_engines" {
  description = "Secrets engines to mount: path => settings. type examples: kv (options.version = \"2\"), transit, pki, database, ssh, totp."
  type = map(object({
    type                      = string
    description               = optional(string, "")
    options                   = optional(map(string), {})
    default_lease_ttl_seconds = optional(number)
    max_lease_ttl_seconds     = optional(number)
  }))
  default = {}
}

# -----------------------------------------------------------------------------
# Auth: userpass (break-glass / labs only)
# -----------------------------------------------------------------------------
variable "userpass" {
  description = "Userpass auth method. Passwords are generated at random and written once; users must change them."
  type = object({
    enabled = optional(bool, false)
    path    = optional(string, "userpass")
    users = optional(map(object({
      policies  = optional(list(string), ["default"])
      token_ttl = optional(string, "1h")
    })), {})
  })
  default = {}
}

# -----------------------------------------------------------------------------
# Auth: OIDC (Microsoft Entra ID by default)
# -----------------------------------------------------------------------------
variable "oidc" {
  description = "OIDC auth method for human users. Set tenant_id for Entra ID, or discovery_url for any other IdP."
  type = object({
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
  })
  default = {}

  validation {
    condition     = !var.oidc.enabled || var.oidc.tenant_id != null || var.oidc.discovery_url != null
    error_message = "oidc.enabled = true requires oidc.tenant_id (Entra ID) or oidc.discovery_url."
  }

  validation {
    condition     = !var.oidc.enabled || var.oidc.client_id != null
    error_message = "oidc.enabled = true requires oidc.client_id."
  }
}

variable "oidc_client_secret" {
  description = "OIDC client secret. Kept out of the oidc object so that object can drive for_each."
  type        = string
  default     = null
  sensitive   = true
}

# -----------------------------------------------------------------------------
# Auth: JWT (workload identity: HCP Terraform, GitHub Actions, GitLab, K8s)
# -----------------------------------------------------------------------------
variable "jwt" {
  description = "JWT auth method for machine identities that present an OIDC token."
  type = object({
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
  })
  default = {}

  validation {
    condition     = !var.jwt.enabled || var.jwt.oidc_discovery_url != null
    error_message = "jwt.enabled = true requires jwt.oidc_discovery_url."
  }
}

# -----------------------------------------------------------------------------
# Auth: AppRole (legacy apps / pipelines without workload identity)
# -----------------------------------------------------------------------------
variable "approle" {
  description = "AppRole auth method. Only roles are created; secret IDs are issued out of band (never kept in Terraform state)."
  type = object({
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
  })
  default = {}
}
