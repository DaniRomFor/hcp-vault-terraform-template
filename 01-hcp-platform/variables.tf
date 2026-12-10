# -----------------------------------------------------------------------------
# General
# -----------------------------------------------------------------------------
variable "hcp_project_id" {
  description = "HCP project ID where the HVN and cluster are created. null = the service principal's default project."
  type        = string
  default     = null
}

variable "name_prefix" {
  description = "Prefix for every HCP resource name (e.g. the customer short name)."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.name_prefix))
    error_message = "name_prefix must be 2-21 chars: lowercase letters, digits and hyphens, starting with a letter."
  }
}

variable "environment" {
  description = "Environment name (e.g. dev, pre, prod). Part of resource names."
  type        = string
  default     = "prod"
}

# -----------------------------------------------------------------------------
# HashiCorp Virtual Network (HVN)
# -----------------------------------------------------------------------------
variable "cloud_provider" {
  description = "Cloud provider that hosts the HVN: aws or azure."
  type        = string
  default     = "azure"

  validation {
    condition     = contains(["aws", "azure"], var.cloud_provider)
    error_message = "cloud_provider must be \"aws\" or \"azure\"."
  }
}

variable "region" {
  description = "Cloud region for the HVN and cluster (e.g. westeurope, eu-west-1)."
  type        = string
}

variable "hvn_cidr" {
  description = "HVN CIDR. Must NOT overlap with any network you plan to peer (VPC/VNet, on-prem)."
  type        = string
  default     = "172.25.16.0/20"

  validation {
    condition     = can(cidrhost(var.hvn_cidr, 0))
    error_message = "hvn_cidr must be a valid IPv4 CIDR."
  }
}

# -----------------------------------------------------------------------------
# HCP Vault Dedicated cluster
# -----------------------------------------------------------------------------
variable "vault_tier" {
  description = <<-EOT
    Provider tier. Mapping to the HCP portal names:
      dev                         -> Development (no SLA, no prod use)
      standard_small|medium|large -> Essentials
      plus_small|medium|large     -> Standard   (performance replication, ...)
  EOT
  type        = string
  default     = "plus_small"

  validation {
    condition = contains([
      "dev",
      "standard_small", "standard_medium", "standard_large",
      "plus_small", "plus_medium", "plus_large",
    ], var.vault_tier)
    error_message = "Invalid vault_tier. See the variable description for valid values."
  }
}

variable "min_vault_version" {
  description = "Minimum Vault version for the cluster (e.g. \"v1.20.0\"). null = HCP default."
  type        = string
  default     = null
}

variable "public_endpoint" {
  description = "Expose a public endpoint. Use false for production (private access via peering / transit gateway / Private Link)."
  type        = bool
  default     = false
}

variable "proxy_endpoint" {
  description = "HCP proxy endpoint: ENABLED gives private clusters a proxied URL for the HCP portal/UI. ENABLED or DISABLED."
  type        = string
  default     = "DISABLED"

  validation {
    condition     = contains(["ENABLED", "DISABLED"], var.proxy_endpoint)
    error_message = "proxy_endpoint must be ENABLED or DISABLED."
  }
}

variable "ip_allowlist" {
  description = "CIDRs allowed to reach the PUBLIC endpoint (max 50). Required when public_endpoint = true."
  type = list(object({
    address     = string
    description = optional(string, "")
  }))
  default = []

  validation {
    condition     = !var.public_endpoint || length(var.ip_allowlist) > 0
    error_message = "When public_endpoint = true, define at least one entry in ip_allowlist (never expose Vault to 0.0.0.0/0)."
  }
}

variable "major_version_upgrade" {
  description = "Major version upgrade policy. upgrade_type: AUTOMATIC, SCHEDULED or MANUAL. The day/time are only used for SCHEDULED."
  type = object({
    upgrade_type            = optional(string, "SCHEDULED")
    maintenance_window_day  = optional(string, "SUNDAY")
    maintenance_window_time = optional(string, "WINDOW_12AM_4AM")
  })
  default = {}

  validation {
    condition     = contains(["AUTOMATIC", "SCHEDULED", "MANUAL"], var.major_version_upgrade.upgrade_type)
    error_message = "upgrade_type must be AUTOMATIC, SCHEDULED or MANUAL."
  }
}

variable "paths_filter" {
  description = "Only for performance-replication secondaries. Leave empty for a primary cluster."
  type        = list(string)
  default     = []
}

variable "create_bootstrap_admin_token" {
  description = "Create a short-lived (6h) admin token for the first run of 03-vault-config. Set to false after you switch to a dedicated auth method."
  type        = bool
  default     = true
}
