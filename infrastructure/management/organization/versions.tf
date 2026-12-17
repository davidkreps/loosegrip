terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Partial configuration; supply the rest at init time:
  #   terraform init -backend-config=backend.hcl
  backend "s3" {
    key          = "management/organization/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  # AWS Organizations is a global service homed in us-east-1.
  region = "us-east-1"

  # Refuse to plan or apply against any other account, whatever AWS_PROFILE says.
  allowed_account_ids = var.allowed_account_ids

  default_tags {
    tags = {
      Project   = "loosegrip"
      ManagedBy = "terraform"
      Stack     = "management/organization"
    }
  }
}
