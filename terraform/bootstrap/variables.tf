variable "aws_profile" {
  description = "AWS SSO/CLI profile for the management account (null = default credential chain)."
  type        = string
  default     = null
}

variable "aws_region" {
  description = "Region for the state bucket and KMS key."
  type        = string
  default     = "us-east-1"
}

variable "github_repo" {
  description = "GitHub repository allowed to assume the Terraform roles, as \"owner/repo\"."
  type        = string
}

variable "apply_environment" {
  description = "GitHub Actions environment allowed to assume the apply role."
  type        = string
  default     = "prod"
}

variable "state_bucket_prefix" {
  description = "Prefix for the state bucket name (account ID and region are appended)."
  type        = string
  default     = "tfstate"
}

variable "role_name_prefix" {
  description = "Prefix for Terraform role names. Bucket and key policies trust roles named \"<prefix>-*\" in the organization."
  type        = string
  default     = "terraform"
}
