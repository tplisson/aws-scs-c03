variable "aws_profile" {
  description = "AWS CLI/SSO profile for the management account (null = default credential chain)."
  type        = string
  default     = null
}

variable "aws_region" {
  description = "Region for the Organizations API endpoint."
  type        = string
  default     = "ap-southeast-1"
}

variable "member_accounts" {
  description = <<-EOT
    Member accounts to create, keyed by account name.
    ou must be "security" or "workloads" or "sandbox". Every email must be unique across ALL AWS accounts.
  EOT
  type = map(object({
    email = string
    ou    = string
  }))

  validation {
    condition     = alltrue([for a in values(var.member_accounts) : contains(["security", "workloads", "sandbox", "EMEA", "APAC", "NAM"], a.ou)])
    error_message = "Each account's OU must start with either \"security\" or \"workloads\" or \"sandbox\" or \"EMEA\" or \"APAC\" or \"NAM\"."
  }

  # validation {
  #   condition = alltrue([
  #     for a in values(var.member_accounts) : anytrue([
  #       for p in ["security", "workload", "sandbox"] : startswith(a.ou, p)
  #     ])
  #   ])
  #   error_message = "Each account's OU must start with either \"security\", \"workload\" or \"sandbox\"."
  # }
  # validation {
  #   condition     = alltrue([for a in values(var.member_accounts) : can(regex("^(security|workload|sandbox)", a.ou))])
  #   error_message = "Each account's OU must start with either \"security\" or \"workload\" or \"sandbox\"."
  # }

  validation {
    condition     = alltrue([for a in values(var.member_accounts) : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", a.email))])
    error_message = "Each account email must look like a valid email address."
  }
}

variable "enable_region_restriction" {
  description = "Attach the region-restriction SCP to the OUs."
  type        = bool
  default     = true
}

variable "allowed_regions" {
  description = "Regions member accounts may use. Keep us-east-1 unless you are sure you do not need CloudFront/WAF/ACM-for-CloudFront or other us-east-1-bound features."
  type        = list(string)
  default     = ["us-east-1", "ap-southeast-1", "ap-southeast-2"]
}

variable "close_accounts_on_destroy" {
  description = "If true, `terraform destroy` CLOSES member accounts. If false, it only removes them from the org (they then need their own payment method)."
  type        = bool
  default     = false
}

variable "budget_email_address" {
  description = "Email address to send budget alerts to."
  type        = string
  default     = null
}