terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Intentionally no backend: this stack starts on local state, then migrates
  # into the bucket it creates. See README.md.
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = "loosegrip"
      ManagedBy = "terraform"
      Stack     = "bootstrap/state-backend"
    }
  }
}
