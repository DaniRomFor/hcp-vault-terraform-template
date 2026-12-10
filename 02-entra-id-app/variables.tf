variable "tenant_id" {
  description = "Entra ID tenant ID. null = tenant of the current credentials."
  type        = string
  default     = null
}

variable "app_display_name" {
  description = "Display name of the app registration."
  type        = string
  default     = "HashiCorp Vault (HCP) - OIDC"
}

variable "owners" {
  description = "Object IDs of the users/service principals that own the app. Empty = the caller."
  type        = list(string)
  default     = []
}

variable "redirect_uris" {
  description = "OIDC redirect URIs: copy output oidc_redirect_uris from 03-vault-config, or build them as described in docs/entra-id-oidc.md."
  type        = list(string)
}

variable "group_membership_claims" {
  description = "Which groups the token carries: SecurityGroup, ApplicationGroup (only groups assigned to the app), All or None."
  type        = list(string)
  default     = ["SecurityGroup"]
}

variable "enable_graph_group_lookup" {
  description = "Request GroupMember.Read.All (application) so Vault can resolve groups overage (users in >200 groups). Needs admin consent."
  type        = bool
  default     = false
}

variable "secret_rotation_days" {
  description = "Client secret rotation period in days. A new secret is created when it expires; update Vault afterwards."
  type        = number
  default     = 180
}

variable "create_groups" {
  description = "Optional Entra security groups to create for Vault access: name => description. Their Object IDs go in 03-vault-config."
  type        = map(string)
  default     = {}
}
