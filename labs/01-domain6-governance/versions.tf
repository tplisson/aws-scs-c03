terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.70"
    }
  }
  # Local state is fine for a sandbox. The state file contains account emails
  # and IDs, so keep it out of git (see .gitignore). To move to S3 later:
  #
  # backend "s3" {
  #   bucket       = var.tf_backend_s3_bucket
  #   key          = "01-dom6/terraform.tfstate"
  #   region       = var.region
  #   use_lockfile = true
  #   encrypt      = true
  # }
}

# Default provider: management account (scs-prep). The trail lives here.
provider "aws" {
  region  = var.region
  profile = var.aws_profile_mgmt
}

# Security-Tooling account: owns the S3 bucket and KMS key.
provider "aws" {
  alias   = "security"
  region  = var.region
  profile = var.aws_profile_security
  # assume_role {
  #   role_arn = "arn:aws:iam::${var.security_account_id}:role/${var.security_role_name}"
  # }
}
