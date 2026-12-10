# Authentication via environment variables (never in tfvars):
#   HCP_CLIENT_ID / HCP_CLIENT_SECRET  -> HCP service principal (project or org level)
#   or HCP Terraform dynamic provider credentials (workload identity).
provider "hcp" {
  project_id = var.hcp_project_id
}
