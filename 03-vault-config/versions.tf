terraform {
  required_version = ">= 1.9.0"

  required_providers {
    vault = {
      source  = "hashicorp/vault"
      version = ">= 5.0.0, < 6.0.0"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.6.0"
    }
  }

  # Remote state (recommended): it contains the generated userpass passwords
  # and the OIDC client secret. See 01-hcp-platform/versions.tf for an example.
  # cloud {
  #   organization = "my-org"
  #   workspaces {
  #     project = "hcp-vault"
  #     name    = "hcp-vault-config"
  #   }
  # }
}
