variable "tf_backend_s3_bucket" {
  description = "S3 bucket for Terraform state (optional)."
  type        = string
  default     = null
}

variable "region" {
  description = "Home region for the trail, bucket and KMS key"
  type        = string
  default     = "ap-southeast-1"
}

variable "aws_profile_mgmt" {
  description = "AWS CLI/SSO profile for the management account (null = default credential chain)."
  type        = string
  default     = null
}

variable "aws_profile_security" {
  description = "AWS CLI/SSO profile for the security account (null = default credential chain)."
  type        = string
  default     = null
}

variable "security_account_id" {
  description = "12-digit account ID of Security-Tooling"
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.security_account_id))
    error_message = "Must be a 12-digit AWS account ID."
  }
}

variable "security_role_name" {
  description = "Role assumed in Security-Tooling"
  type        = string
  default     = "OrganizationAccountAccessRole"
}

variable "trail_name" {
  type    = string
  default = "org-trail"
}

variable "log_retention_days" {
  description = "Days before log objects expire"
  type        = number
  default     = 365
}
