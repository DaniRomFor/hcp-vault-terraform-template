output "hvn_id" {
  description = "HVN ID (needed for peering / transit gateway attachments)."
  value       = hcp_hvn.this.hvn_id
}

output "hvn_self_link" {
  description = "HVN self link (used by peering resources)."
  value       = hcp_hvn.this.self_link
}

output "cluster_id" {
  description = "HCP Vault cluster ID."
  value       = hcp_vault_cluster.this.cluster_id
}

output "vault_version" {
  description = "Vault version running on the cluster."
  value       = hcp_vault_cluster.this.vault_version
}

output "vault_private_endpoint_url" {
  description = "Private endpoint URL (reachable from peered networks)."
  value       = hcp_vault_cluster.this.vault_private_endpoint_url
}

output "vault_public_endpoint_url" {
  description = "Public endpoint URL (empty if public_endpoint = false)."
  value       = hcp_vault_cluster.this.vault_public_endpoint_url
}

output "vault_proxy_endpoint_url" {
  description = "Proxy endpoint URL (empty if proxy_endpoint = DISABLED)."
  value       = hcp_vault_cluster.this.vault_proxy_endpoint_url
}

output "vault_addr" {
  description = "Address that 03-vault-config should use: public if enabled, otherwise private."
  value       = var.public_endpoint ? hcp_vault_cluster.this.vault_public_endpoint_url : hcp_vault_cluster.this.vault_private_endpoint_url
}

output "vault_root_namespace" {
  description = "Top-level namespace available to customers on HCP Vault Dedicated."
  value       = hcp_vault_cluster.this.namespace
}

output "bootstrap_admin_token" {
  description = "Short-lived (6h) admin token for the first run of 03-vault-config."
  value       = try(hcp_vault_cluster_admin_token.bootstrap[0].token, null)
  sensitive   = true
}
