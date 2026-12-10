# Platform team: administers the "admin" namespace and every child namespace.
# Equivalent to the bootstrap admin token, so grant it to a small IdP group.

path "*" {
  capabilities = ["create", "read", "update", "patch", "delete", "list", "sudo"]
}
