terraform {
  # >= 1.9 is required for cross-variable validation (public endpoint <-> allowlist).
  required_version = ">= 1.9.0"

  required_providers {
    hcp = {
      source  = "hashicorp/hcp"
      version = ">= 0.100.0, < 1.0.0"
    }
  }

  # ---------------------------------------------------------------------------
  # Remote state (recommended). This state holds the bootstrap admin token, so
  # it must be stored in an encrypted, access-controlled backend.
  # Uncomment ONE of the options below, or copy backend.tf.example.
  # ---------------------------------------------------------------------------
  # cloud {
  #   organization = "my-org"
  #   workspaces {
  #     project = "hcp-vault"
  #     name    = "hcp-vault-platform"
  #   }
  # }
}
