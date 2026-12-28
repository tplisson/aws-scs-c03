terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }

  # State lives in the management-account bucket. Use partial config:
  #   terraform init -backend-config=backend.hcl
  backend "s3" {}
}

# Run once per member account, with a profile for THAT account.
provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}
