terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.70"
    }
  }
  # Local state is fine for a sandbox. The state file contains account emails
  # and IDs, so keep it out of git (see .gitignore). To move to S3 later:
  #
  # backend "s3" {
  #   bucket       = var.tf_backend_s3_bucket
  #   key          = "org/terraform.tfstate"
  #   region       = var.region
  #   use_lockfile = true
  #   encrypt      = true
  # }
}

# Run this against the MANAGEMENT account. AWS Organizations is a global
# service whose API endpoint lives in us-east-1.
provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}
