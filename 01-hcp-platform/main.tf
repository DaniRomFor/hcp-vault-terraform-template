locals {
  hvn_id     = "${var.name_prefix}-hvn-${var.environment}"
  cluster_id = "${var.name_prefix}-vault-${var.environment}"
}

# -----------------------------------------------------------------------------
# HashiCorp Virtual Network
# -----------------------------------------------------------------------------
resource "hcp_hvn" "this" {
  hvn_id         = local.hvn_id
  cloud_provider = var.cloud_provider
  region         = var.region
  cidr_block     = var.hvn_cidr
}

# -----------------------------------------------------------------------------
# HCP Vault Dedicated cluster
# -----------------------------------------------------------------------------
resource "hcp_vault_cluster" "this" {
  cluster_id        = local.cluster_id
  hvn_id            = hcp_hvn.this.hvn_id
  tier              = var.vault_tier
  min_vault_version = var.min_vault_version
  public_endpoint   = var.public_endpoint
  proxy_endpoint    = var.proxy_endpoint
  paths_filter      = length(var.paths_filter) > 0 ? var.paths_filter : null

  dynamic "ip_allowlist" {
    for_each = var.public_endpoint ? var.ip_allowlist : []
    content {
      address     = ip_allowlist.value.address
      description = ip_allowlist.value.description
    }
  }

  # The dev tier does not support upgrade configuration.
  dynamic "major_version_upgrade_config" {
    for_each = var.vault_tier == "dev" ? [] : [var.major_version_upgrade]
    content {
      upgrade_type            = major_version_upgrade_config.value.upgrade_type
      maintenance_window_day  = major_version_upgrade_config.value.upgrade_type == "SCHEDULED" ? major_version_upgrade_config.value.maintenance_window_day : null
      maintenance_window_time = major_version_upgrade_config.value.upgrade_type == "SCHEDULED" ? major_version_upgrade_config.value.maintenance_window_time : null
    }
  }

  # ---------------------------------------------------------------------------
  # Audit log and metrics streaming (Essentials/Standard tiers). Enable once
  # the SIEM / observability target is known. Supported targets include
  # Splunk, Datadog, Grafana, Elasticsearch, AWS CloudWatch and Azure Monitor.
  # ---------------------------------------------------------------------------
  # audit_log_config {
  #   splunk_hecendpoint = "https://splunk.example.com:8088"
  #   splunk_token       = var.splunk_token
  # }
  # metrics_config {
  #   datadog_api_key = var.datadog_api_key
  #   datadog_region  = "eu1"
  # }

  lifecycle {
    # Destroying the cluster destroys every secret in it. To really delete it,
    # remove this line first, on purpose.
    prevent_destroy = true
  }
}

# -----------------------------------------------------------------------------
# Bootstrap admin token: valid for 6h and scoped to the "admin" namespace.
# Use it ONLY for the first run of 03-vault-config, then switch to a
# dedicated auth method (JWT workload identity from HCP Terraform / CI) and
# set create_bootstrap_admin_token = false.
# -----------------------------------------------------------------------------
resource "hcp_vault_cluster_admin_token" "bootstrap" {
  count      = var.create_bootstrap_admin_token ? 1 : 0
  cluster_id = hcp_vault_cluster.this.cluster_id
}
