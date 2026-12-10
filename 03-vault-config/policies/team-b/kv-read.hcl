# Applications of team-b: read secrets from the "kv" KV v2 mount.

path "kv/data/*" {
  capabilities = ["read"]
}

path "kv/metadata/*" {
  capabilities = ["read", "list"]
}
