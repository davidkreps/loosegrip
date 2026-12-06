terraform {
  required_version = ">= 1.10.0"

  required_providers {
    github = {
      source  = "integrations/github"
      version = "~> 6.13"
    }
  }

  # Intentionally no backend yet: the S3 state bucket (ADR-0002) is not applied.
  # This stack starts on local state and migrates later. See README.md.
}

# Authentication comes from the GITHUB_TOKEN environment variable
# (e.g. GITHUB_TOKEN=$(gh auth token)); never put a token in code or tfvars.
provider "github" {
  owner = var.owner
}
