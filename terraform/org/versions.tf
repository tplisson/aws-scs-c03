terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }

  # Local state is fine for a sandbox. The state file contains account emails
  # and IDs, so keep it out of git (see .gitignore). To move to S3 later:
  #
  # After running ../bootstrap, migrate to the encrypted S3 backend:
  # backend "s3" {
  #   bucket       = "tfstate-<mgmt-account-id>-us-east-1"
  #   key          = "org/terraform.tfstate"
  #   region       = "us-east-1"
  #   encrypt      = true
  #   kms_key_id   = "alias/terraform-state"
  #   use_lockfile = true
  # }
}

# Run this against the MANAGEMENT account. AWS Organizations is a global
# service whose API endpoint lives in us-east-1.
provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}
