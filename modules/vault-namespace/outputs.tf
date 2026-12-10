output "namespace" {
  description = "Namespace path relative to the provider namespace (null = provider namespace)."
  value       = local.namespace
}

output "namespace_fq" {
  description = "Fully qualified namespace path (e.g. admin/team-a). Use it as VAULT_NAMESPACE."
  value       = local.namespace_fq
}

output "policies" {
  description = "Names of the policies created."
  value       = keys(vault_policy.this)
}

output "secrets_engines" {
  description = "Mounted secrets engines: path => type."
  value       = { for k, m in vault_mount.this : k => m.type }
}

output "auth_mount_accessors" {
  description = "Accessors of the auth methods enabled (for identity aliases, Sentinel, audit filters)."
  value = merge(
    { for m in vault_auth_backend.userpass : m.path => m.accessor },
    { for m in vault_auth_backend.approle : m.path => m.accessor },
    { for m in vault_jwt_auth_backend.oidc : m.path => m.accessor },
    { for m in vault_jwt_auth_backend.jwt : m.path => m.accessor },
  )
}

output "oidc_redirect_uris" {
  description = "Redirect URIs to register in the IdP application (empty if OIDC is disabled)."
  value       = var.oidc.enabled ? local.oidc_redirect_uris : []
}

output "approle_role_ids" {
  description = "AppRole role IDs (not secret by themselves)."
  value       = { for k, r in vault_approle_auth_backend_role.this : k => r.role_id }
}

output "userpass_initial_passwords" {
  description = "Initial userpass passwords. Hand them over through a secure channel; users must change them."
  value       = { for k, p in random_password.userpass : k => p.result }
  sensitive   = true
}
