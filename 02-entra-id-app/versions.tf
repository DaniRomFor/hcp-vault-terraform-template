terraform {
  required_version = ">= 1.9.0"

  required_providers {
    azuread = {
      source  = "hashicorp/azuread"
      version = ">= 3.0.0, < 4.0.0"
    }
    time = {
      source  = "hashicorp/time"
      version = ">= 0.12.0"
    }
  }

  # cloud {
  #   organization = "my-org"
  #   workspaces {
  #     project = "hcp-vault"
  #     name    = "hcp-vault-entra-id"
  #   }
  # }
}
