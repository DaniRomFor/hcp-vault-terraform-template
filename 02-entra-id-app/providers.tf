# Authentication: az login, a service principal (ARM_CLIENT_ID / ARM_CLIENT_SECRET)
# or OIDC workload identity. The identity needs Application.ReadWrite.OwnedBy
# (or the Application Developer / Cloud Application Administrator role) and,
# if create_groups is used, Group.ReadWrite.All.
provider "azuread" {
  tenant_id = var.tenant_id
}
