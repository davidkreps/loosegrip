terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Partial configuration: the bucket name contains the account ID, so it is
  # supplied at init time from the git-ignored backend.hcl, never committed.
  # The first apply runs on local state through a git-ignored
  # backend_override.tf, because this stack creates the bucket. See README.md.
  backend "s3" {
    key          = "loosegrip-shared-services/state-backend/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = var.region

  # Refuse to plan or apply against any other account, whatever AWS_PROFILE says.
  allowed_account_ids = var.allowed_account_ids

  default_tags {
    tags = {
      Project   = "loosegrip"
      ManagedBy = "terraform"
      Stack     = "loosegrip-shared-services/state-backend"
    }
  }
}
