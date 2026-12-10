output "namespaces" {
  description = "Summary of every namespace configured."
  value = {
    for k, m in module.namespace : k => {
      namespace_fq         = m.namespace_fq
      policies             = m.policies
      secrets_engines      = m.secrets_engines
      auth_mount_accessors = m.auth_mount_accessors
      approle_role_ids     = m.approle_role_ids
    }
  }
}

output "oidc_redirect_uris" {
  description = "All OIDC redirect URIs. Register them in the Entra ID app (02-entra-id-app)."
  value       = distinct(flatten([for m in module.namespace : m.oidc_redirect_uris]))
}

output "userpass_initial_passwords" {
  description = "Initial userpass passwords per namespace. Read with: terraform output -json userpass_initial_passwords"
  value       = { for k, m in module.namespace : k => m.userpass_initial_passwords }
  sensitive   = true
}
