resource "aws_organizations_organization" "this" {
  # (resource arguments)
  aws_service_access_principals = [
    "account.amazonaws.com",
    "cloudtrail.amazonaws.com",
    "config.amazonaws.com",
    "iam.amazonaws.com",
    "sso.amazonaws.com",
  ]
  enabled_policy_types = [
    "SERVICE_CONTROL_POLICY",
    "RESOURCE_CONTROL_POLICY",
    "TAG_POLICY"
  ]
}

resource "aws_organizations_organizational_unit" "security" {
  name      = "Security"
  parent_id = aws_organizations_organization.this.roots[0].id
}
resource "aws_organizations_account" "security_tooling" {
  name              = "Security-Tooling"
  email             = var.member_accounts.security-tooling.email
  parent_id         = aws_organizations_organizational_unit.security.id
  close_on_deletion = true
}
# resource "aws_organizations_account" "log_archive" {
#   name              = "Log-Archive"
#   email             = var.member_accounts.log-archive.email
#   parent_id         = aws_organizations_organizational_unit.security.id
#   close_on_deletion = true
# }



resource "aws_organizations_organizational_unit" "workloads" {
  name      = "Workloads"
  parent_id = aws_organizations_organization.this.roots[0].id
}
resource "aws_organizations_account" "workload01" {
  name              = "Workload01"
  email             = var.member_accounts.workload01.email
  parent_id         = aws_organizations_organizational_unit.workloads.id
  close_on_deletion = true
}
resource "aws_organizations_organizational_unit" "apac" {
  name      = "APAC"
  parent_id = aws_organizations_organizational_unit.workloads.id
}
# resource "aws_organizations_account" "workload_apac_01" {
#   name              = "workload-APAC-01"
#   email             = var.member_accounts.workload-APAC-01.email
#   parent_id         = aws_organizations_organizational_unit.apac.id
#   close_on_deletion = true
# }
resource "aws_organizations_organizational_unit" "emea" {
  name      = "EMEA"
  parent_id = aws_organizations_organizational_unit.workloads.id
}
# resource "aws_organizations_account" "workload_emea_01" {
#   name              = "workload-EMEA-01"
#   email             = var.member_accounts.workload-EMEA-01.email
#   parent_id         = aws_organizations_organizational_unit.emea.id
#   close_on_deletion = true
# }
resource "aws_organizations_organizational_unit" "nam" {
  name      = "NAM"
  parent_id = aws_organizations_organizational_unit.workloads.id
}
# resource "aws_organizations_account" "workload_nam_01" {
#   name              = "workload-NAM-01"
#   email             = var.member_accounts.workload-NAM-01.email
#   parent_id         = aws_organizations_organizational_unit.nam.id
#   close_on_deletion = true
# }

resource "aws_organizations_organizational_unit" "sandbox" {
  name      = "Sandbox"
  parent_id = aws_organizations_organization.this.roots[0].id
}
# resource "aws_organizations_account" "sandbox01" {
#   name              = "Sandbox01"
#   email             = var.member_accounts.sandbox01.email
#   parent_id         = aws_organizations_organizational_unit.sandbox.id
#   close_on_deletion = true
# }
resource "aws_organizations_account" "sandbox02" {
  name              = "Sandbox02"
  email             = var.member_accounts.sandbox02.email
  parent_id         = aws_organizations_organizational_unit.sandbox.id
  close_on_deletion = true
}

resource "aws_organizations_organizational_unit" "decommissioned" {
  name      = "Decommissioned"
  parent_id = aws_organizations_organization.this.roots[0].id
}
# resource "aws_organizations_account" "decommissioned01" {
#   name              = "Sandbox01"
#   email             = var.member_accounts.decommissioned01.email
#   parent_id         = aws_organizations_organizational_unit.decommissioned.id
#   close_on_deletion = true
# }
# resource "aws_organizations_account" "decommissioned02" {
#   name              = "Sandbox02"
#   email             = var.member_accounts.decommissioned02.email
#   parent_id         = aws_organizations_organizational_unit.decommissioned.id
#   close_on_deletion = true
# }

# data "aws_iam_policy_document" "example" {
#   statement {
#     effect    = "Allow"
#     actions   = ["*"]
#     resources = ["*"]
#   }
# }

# resource "aws_organizations_policy" "example" {
#   name    = "example"
#   content = data.aws_iam_policy_document.example.json
# }


resource "aws_budgets_budget" "all_monthly" {
  name              = "budget-all-monthly"
  budget_type       = "COST"
  limit_amount      = "10"
  limit_unit        = "USD"
  time_period_end   = "2086-12-31_00:00"
  time_period_start = "2026-12-01_00:00"
  time_unit         = "MONTHLY"

  # cost_filter {
  #   name = "Service"
  #   values = [
  #     "Amazon Elastic Compute Cloud - Compute",
  #   ]
  # }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 50
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = [var.budget_email_address]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 75
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = [var.budget_email_address]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 90
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = [var.budget_email_address]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = [var.budget_email_address]
  }

  tags = {
    Tag1 = "Value1"
    Tag2 = "Value2"
  }
}
