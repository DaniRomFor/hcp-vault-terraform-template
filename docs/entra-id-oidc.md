# Microsoft Entra ID OIDC integration

Human users sign in to Vault with their Entra ID account. Authorization uses
**Entra security groups**: each group's Object ID is mapped to a Vault **external
group**, and that group carries the policies.

```
Entra user ──▶ member of Entra group (Object ID) ──▶ Vault external group ──▶ policies
```

## 1. App registration

### Option A: Terraform (`02-entra-id-app`)

Creates the app registration, service principal, delegated permission consent,
a client secret that rotates automatically, and (optionally) the security
groups. Outputs: `tenant_id`, `client_id`, `client_secret`, `group_object_ids`.

### Option B: manual (portal)

1. **App registrations > New registration**: single tenant. Platform **Web**.
2. **Redirect URIs**: register every URI in `terraform output oidc_redirect_uris`
   (layer 03). For each namespace that has OIDC enabled:
   - `https://<vault-addr>/ui/vault/auth/<mount>/oidc/callback`
   - `https://<vault-addr>/ui/vault/auth/<mount>/oidc/callback?namespace=admin/<ns>`
   - `http://localhost:8250/oidc/callback` (CLI)
3. **Certificates & secrets**: create a client secret.
4. **Token configuration**: add the **groups claim** (Security groups, Group ID)
   and the optional `email` claim to the ID token.
5. **API permissions**: Microsoft Graph delegated `openid`, `profile`, `email`,
   `User.Read`, then grant admin consent.

## 2. Vault configuration (`03-vault-config`)

```hcl
oidc = {
  enabled   = true
  tenant_id = "<tenant-id>"
  client_id = "<client-id>"
  roles = {
    default = {}                       # user_claim = email, groups_claim = groups
  }
  groups = {
    vault-admins = {
      idp_group_id = "<entra-group-object-id>"
      policies     = ["vault-admins"]
    }
  }
}
```

Pass the secret through the environment:

```bash
export TF_VAR_oidc_client_secret="$(terraform -chdir=../02-entra-id-app output -raw client_secret)"
# or, with one app per namespace:
export TF_VAR_oidc_client_secrets='{"team-a":"...","team-b":"..."}'
```

A single app registration can serve every namespace: each namespace has its own
OIDC mount and redirect URI, and all of them are registered in the same app.

## 3. Test

```bash
export VAULT_ADDR=https://<vault-addr>:8200
export VAULT_NAMESPACE=admin/team-a
vault login -method=oidc -path=oidc role=default
vault token lookup        # check identity_policies
```

UI: choose the namespace, then the **OIDC** method, then **Sign in with OIDC Provider**.

## Troubleshooting

| Symptom | Cause / fix |
|---------|-------------|
| `AADSTS50011: redirect URI mismatch` | The URI (including `?namespace=...`) is not registered in the app. Compare it with `terraform output oidc_redirect_uris`. |
| Login works but no policies | The token has no `groups` claim: add it under Token configuration. Check that `idp_group_id` is the group **Object ID**, not its name. |
| Users in many groups get no policies | Groups overage (>200 groups). Set `enable_graph_group_lookup = true` (layer 02) and `fetch_groups_from_graph = true` (layer 03), then grant admin consent for `GroupMember.Read.All`. Or use `group_membership_claims = ["ApplicationGroup"]` and assign only the relevant groups to the app. |
| `claim "email" not found` | Add the optional `email` claim, or use `user_claim = "preferred_username"` (UPN) or `"oid"`. |
| CLI login hangs | Port 8250 is busy, or `http://localhost:8250/oidc/callback` is not registered. |
