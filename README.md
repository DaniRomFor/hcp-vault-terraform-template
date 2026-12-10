# HCP Vault Dedicated: Terraform starter template

Terraform template for deploying a new **HCP Vault Dedicated** cluster and its
initial configuration: the network (HVN), the cluster, namespaces, policies,
secrets engines and auth methods (Microsoft Entra ID OIDC, userpass, JWT
workload identity and AppRole). Each namespace is configured separately.

> Use this repository as a GitHub **template** ("Use this template"), then
> adjust the `*.tfvars` files for the customer.

## Layout

```
.
├── 01-hcp-platform/        HVN + HCP Vault cluster + bootstrap admin token
├── 02-entra-id-app/        (optional) Entra ID app registration, secret and groups for OIDC
├── 03-vault-config/        Namespaces and everything inside them
│   ├── main.tf             One module instance per entry in var.namespaces
│   ├── policies/
│   │   ├── _common/        Policies created in EVERY namespace (unless disabled)
│   │   ├── admin/          Policies of the top-level "admin" namespace
│   │   └── <namespace>/    Policies of one namespace (file name = policy name)
│   └── terraform.tfvars.example
├── modules/vault-namespace/  Reusable module: one namespace and its config
├── scripts/vault-env.sh    Exports VAULT_ADDR / VAULT_TOKEN / TF_VAR_* from the outputs
├── docs/entra-id-oidc.md   Entra ID integration guide
└── .github/workflows/      CI: fmt, validate and tflint on every PR
```

Each numbered folder is an **independent root module with its own state**. The
split keeps the cluster lifecycle (rarely changes, `prevent_destroy`) apart from
the Vault configuration (changes often), and lets each layer use different
credentials.

```
┌──────────────────┐   vault_addr    ┌──────────────────┐   client_id/secret   ┌──────────────────┐
│ 01-hcp-platform  │ ──────────────▶ │ 02-entra-id-app  │ ───────────────────▶ │ 03-vault-config  │
│ HVN, cluster     │   admin token ─────────────────────────────────────────▶  │ namespaces, auth │
└──────────────────┘                 └──────────────────┘                      └──────────────────┘
```

## What each namespace can have

Every entry in `namespaces` (in `03-vault-config/terraform.tfvars`) creates a
namespace under `admin/` and can enable any combination of:

| Feature           | Key               | Notes |
|-------------------|-------------------|-------|
| Metadata          | `custom_metadata` | Owner, cost center, ... |
| ACL policies      | `policies/<ns>/*.hcl`, `policies` (inline), `include_common_policies` | Precedence: `_common` < folder < inline |
| Secrets engines   | `secrets_engines` | Any type: `kv` (v2), `transit`, `pki`, `database`, `ssh`, ... |
| OIDC (Entra ID)   | `oidc`            | Roles + Entra groups mapped to Vault external groups/policies |
| Userpass          | `userpass`        | Break-glass / labs. Random password, written once |
| JWT               | `jwt`             | HCP Terraform, GitHub Actions, GitLab, Kubernetes |
| AppRole           | `approle`         | Roles only; secret IDs are never stored in state |

The **`admin`** entry with `create_namespace = false` configures the top-level
HCP namespace itself (platform admins, auditors, Terraform identity, break-glass).

Minimal example:

```hcl
namespaces = {
  team-a = {
    secrets_engines = {
      secret = { type = "kv", options = { version = "2" } }
    }
    oidc = {
      enabled   = true
      tenant_id = "<entra-tenant-id>"
      client_id = "<app-client-id>"
      groups = {
        team-a-admins = { idp_group_id = "<entra-group-object-id>", policies = ["namespace-admin"] }
      }
    }
  }
}
```

See [03-vault-config/terraform.tfvars.example](03-vault-config/terraform.tfvars.example)
for a complete example with three namespaces.

## Prerequisites

| Tool / access | Purpose |
|---------------|---------|
| Terraform >= 1.9 | All layers |
| HCP service principal (Contributor in the HCP project) | `01-hcp-platform`: `HCP_CLIENT_ID`, `HCP_CLIENT_SECRET` |
| Entra ID: Application Developer / Cloud Application Administrator | `02-entra-id-app` (or create the app manually) |
| Network access to the Vault endpoint | `03-vault-config`: public endpoint + `ip_allowlist`, or a runner/agent in a peered network |

## Quick start

### 1. Platform: HVN and cluster

```bash
cd 01-hcp-platform
cp terraform.tfvars.example terraform.tfvars   # edit
export HCP_CLIENT_ID=... HCP_CLIENT_SECRET=...
terraform init && terraform apply
```

> **Tier naming:** `plus_*` is the **Standard** tier in the HCP portal,
> `standard_*` is **Essentials**, and `dev` is **Development**.

The cluster has `prevent_destroy = true`. For a **private** cluster (the
production default), set up connectivity (AWS peering / Transit Gateway, Azure
VNet peering) before running layer 03, or run Terraform from a peered network
(for example an HCP Terraform agent).

### 2. (Optional) Entra ID application

```bash
cd ../02-entra-id-app
cp terraform.tfvars.example terraform.tfvars   # set redirect_uris and groups
az login
terraform init && terraform apply
terraform output client_id
terraform output group_object_ids
```

Copy `tenant_id`, `client_id` and the group Object IDs into
`03-vault-config/terraform.tfvars`. Details and the manual alternative are in
[docs/entra-id-oidc.md](docs/entra-id-oidc.md).

### 3. Vault configuration

```bash
cd ../03-vault-config
cp terraform.tfvars.example terraform.tfvars   # edit namespaces
source ../scripts/vault-env.sh                 # WITH_ENTRA=1 to also export the OIDC secret
terraform init && terraform apply

terraform output oidc_redirect_uris            # must all be registered in the Entra app
terraform output -json userpass_initial_passwords
```

### 4. Retire the bootstrap token

The admin token from layer 01 is valid for **6 hours** and is meant only for the
first run. After that:

1. Keep the `jwt-tfc` mount and the `terraform` role in the `admin` namespace
   (see the example tfvars), and set these variables on the `03-vault-config`
   workspace in HCP Terraform:
   `TFC_VAULT_PROVIDER_AUTH=true`, `TFC_VAULT_ADDR`, `TFC_VAULT_NAMESPACE=admin`,
   `TFC_VAULT_AUTH_PATH=jwt-tfc`, `TFC_VAULT_RUN_ROLE=terraform`.
2. Set `create_bootstrap_admin_token = false` in `01-hcp-platform` and apply.

For GitHub Actions, use the same pattern with a `jwt` mount bound to
`https://token.actions.githubusercontent.com` (see `team-b` in the example).

## Adding a namespace

1. Add an entry to `namespaces` in `03-vault-config/terraform.tfvars`.
2. (Optional) Create `03-vault-config/policies/<name>/` with one `.hcl` file per policy.
3. If it uses OIDC, register its redirect URI in the Entra app
   (`terraform output oidc_redirect_uris`).
4. `terraform plan` and `terraform apply`.

Nested namespaces (`admin/bu1/team-x`): see the commented module block at the
end of [03-vault-config/main.tf](03-vault-config/main.tf).

## Security notes

- **State is sensitive.** Layer 01 holds the admin token, and layer 03 holds the
  generated userpass passwords and the OIDC client secret. Use an encrypted
  remote backend with restricted access (HCP Terraform, or S3 / Azure Storage
  with encryption). A commented `cloud {}` block is in each `versions.tf`.
- **No secrets in tfvars.** Tokens and client secrets are passed as environment
  variables (`VAULT_TOKEN`, `TF_VAR_oidc_client_secret`) or as sensitive workspace
  variables. `*.tfvars` is git-ignored; only `*.tfvars.example` is committed.
- **Userpass** is meant for break-glass accounts. The password is generated once
  and never overwritten by Terraform (`ignore_changes`), so users can change it
  and policy changes still apply. Store it in a safe and alert on its use.
- **AppRole secret IDs** are not created by Terraform. Issue them through a trusted
  orchestrator (CI or a platform team) with response wrapping.
- **Prefer a private endpoint** for production. If you use the public endpoint,
  `ip_allowlist` is mandatory (enforced by validation).
- Enable **audit log streaming** in `01-hcp-platform/main.tf` (`audit_log_config`)
  as soon as the SIEM target is known.

## Validated with

- Terraform 1.9, `hashicorp/hcp` >= 0.100, `hashicorp/vault` 5.x, `hashicorp/azuread` 3.x.
- Layer 03 was applied end to end against Vault Enterprise 2.2 with an `admin`
  namespace (mimicking HCP), and a second plan showed no changes.

## Next steps / extension points

- Network: AWS peering / Transit Gateway, or Azure VNet peering to the HVN.
- Secrets engines configuration: PKI hierarchy, database dynamic secrets, cloud
  secrets engines (AWS, Azure, GCP).
- Additional auth methods: Kubernetes, Azure (managed identities), AWS IAM.
- Performance replication (secondary cluster with `paths_filter`).
- Sentinel / EGP policies (Standard tier and above).
