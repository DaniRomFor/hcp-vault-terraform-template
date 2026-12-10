# Full administration of the namespace it is created in (and its children).
# Applied to the namespace's admin group. Paths are relative to the namespace.

path "*" {
  capabilities = ["create", "read", "update", "patch", "delete", "list", "sudo"]
}
