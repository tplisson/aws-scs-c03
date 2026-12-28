variable "name_prefix" {
  description = "Prefix for role and policy names. The state bucket and KMS policies match roles named \"<prefix>-*\"."
  type        = string
  default     = "terraform"
}

variable "github_repo" {
  description = "GitHub repository allowed to assume the roles, as \"owner/repo\"."
  type        = string
}

variable "apply_environment" {
  description = "GitHub Actions environment whose jobs may assume the apply role (protect it with required reviewers)."
  type        = string
  default     = "prod"
}

variable "create_oidc_provider" {
  description = "Create the GitHub OIDC provider in this account (set false if it already exists)."
  type        = bool
  default     = true
}

variable "state_bucket_arn" {
  description = "ARN of the S3 bucket that holds Terraform state."
  type        = string
}

variable "state_kms_key_arn" {
  description = "ARN of the KMS key encrypting the state bucket."
  type        = string
}

variable "apply_policy_json" {
  description = "Optional inline IAM policy (JSON) granting the apply role what its stack manages."
  type        = string
  default     = null
}

variable "apply_managed_policy_arns" {
  description = "Optional managed policies attached to the apply role."
  type        = list(string)
  default     = []
}

variable "enable_member_boundary" {
  description = "Create a permissions boundary for the apply role that blocks Organizations changes and tampering with the Terraform roles, OIDC provider and the boundary itself. Use in member accounts, not the management account."
  type        = bool
  default     = false
}

variable "max_session_duration" {
  description = "Maximum session length in seconds for both roles."
  type        = number
  default     = 3600
}
