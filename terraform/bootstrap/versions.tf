terraform {
  required_version = ">= 1.10" # S3 native state locking (use_lockfile)

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }

  # No backend on the first run (local state). After the first apply, copy
  # backend.tf.example to backend.tf and run: terraform init -migrate-state
}

# Run against the MANAGEMENT account.
provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}
