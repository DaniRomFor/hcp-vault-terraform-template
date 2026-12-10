# Identity used by Terraform (HCP Terraform / CI via JWT) to run 03-vault-config.

# Namespaces
path "sys/namespaces/*" {
  capabilities = ["create", "read", "update", "patch", "delete", "list"]
}

# Policies, auth methods and secrets engines in admin and every child namespace
path "+/sys/policies/acl/*" {
  capabilities = ["create", "read", "update", "delete", "list"]
}
path "sys/policies/acl/*" {
  capabilities = ["create", "read", "update", "delete", "list"]
}

path "+/sys/auth" {
  capabilities = ["read"]
}
path "+/sys/auth/*" {
  capabilities = ["create", "read", "update", "delete", "sudo"]
}
path "sys/auth" {
  capabilities = ["read"]
}
path "sys/auth/*" {
  capabilities = ["create", "read", "update", "delete", "sudo"]
}

path "+/sys/mounts" {
  capabilities = ["read"]
}
path "+/sys/mounts/*" {
  capabilities = ["create", "read", "update", "delete"]
}
path "sys/mounts" {
  capabilities = ["read"]
}
path "sys/mounts/*" {
  capabilities = ["create", "read", "update", "delete"]
}

# Auth method configuration (roles, users, groups)
path "+/auth/*" {
  capabilities = ["create", "read", "update", "delete", "list"]
}
path "auth/*" {
  capabilities = ["create", "read", "update", "delete", "list"]
}

# Identity (external groups and aliases)
path "+/identity/*" {
  capabilities = ["create", "read", "update", "delete", "list"]
}
path "identity/*" {
  capabilities = ["create", "read", "update", "delete", "list"]
}

# Required by the Vault provider to create child tokens
path "auth/token/create" {
  capabilities = ["update"]
}
path "auth/token/lookup-self" {
  capabilities = ["read"]
}
