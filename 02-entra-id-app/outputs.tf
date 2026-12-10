output "tenant_id" {
  description = "Entra tenant ID -> oidc.tenant_id in 03-vault-config."
  value       = data.azuread_client_config.current.tenant_id
}

output "client_id" {
  description = "Application (client) ID -> oidc.client_id in 03-vault-config."
  value       = azuread_application.vault.client_id
}

output "client_secret" {
  description = "Client secret -> TF_VAR_oidc_client_secret for 03-vault-config."
  value       = azuread_application_password.vault.value
  sensitive   = true
}

output "client_secret_expires" {
  description = "Client secret expiry date."
  value       = azuread_application_password.vault.end_date
}

output "group_object_ids" {
  description = "Object IDs of the groups created -> oidc.groups[*].idp_group_id in 03-vault-config."
  value       = { for k, g in azuread_group.vault : k => g.object_id }
}
