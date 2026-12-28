variable "aws_profile" {
  description = "AWS SSO/CLI profile for the member account."
  type        = string
}

variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "github_repo" {
  description = "GitHub repository allowed to assume the Terraform roles, as \"owner/repo\"."
  type        = string
}

variable "apply_environment" {
  type    = string
  default = "prod"
}

variable "role_name_prefix" {
  type    = string
  default = "terraform"
}

variable "state_bucket_arn" {
  description = "From the bootstrap output."
  type        = string
}

variable "state_kms_key_arn" {
  description = "From the bootstrap output."
  type        = string
}

variable "apply_managed_policy_arns" {
  description = "Policies for the apply role in this account. AdministratorAccess is acceptable in a sandbox ONLY because the permissions boundary blocks Organizations changes and tampering with the Terraform roles; tighten per stack for real use."
  type        = list(string)
  default     = ["arn:aws:iam::aws:policy/AdministratorAccess"]
}
