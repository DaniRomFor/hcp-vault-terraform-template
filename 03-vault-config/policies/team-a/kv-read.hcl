# Applications of team-a: read secrets from the "secret" KV v2 mount.

path "secret/data/*" {
  capabilities = ["read"]
}

path "secret/metadata/*" {
  capabilities = ["read", "list"]
}
