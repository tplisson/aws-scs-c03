# ---------------------------------------------------------------------------
# Organization
# ---------------------------------------------------------------------------
resource "aws_organizations_organization" "this" {
  feature_set = "ALL"

  # Trusted access for the services used in the SCS-C03 labs.
  aws_service_access_principals = [
    "access-analyzer.amazonaws.com",
    "account.amazonaws.com",
    "backup.amazonaws.com",
    "cloudtrail.amazonaws.com",
    "config.amazonaws.com",
    "guardduty.amazonaws.com",
    "inspector2.amazonaws.com",
    "macie.amazonaws.com",
    "member.org.stacksets.cloudformation.amazonaws.com",
    "ram.amazonaws.com",
    "securityhub.amazonaws.com",
    "sso.amazonaws.com",
  ]

  enabled_policy_types = [
    "SERVICE_CONTROL_POLICY",
    "RESOURCE_CONTROL_POLICY", # enabled now, policies come in Lab 6.1
    "TAG_POLICY",              # enabled now, policies come in Lab 6.3
  ]
}

# ---------------------------------------------------------------------------
# Organizational units
# ---------------------------------------------------------------------------
resource "aws_organizations_organizational_unit" "security" {
  name      = "Security"
  parent_id = aws_organizations_organization.this.roots[0].id
}

resource "aws_organizations_organizational_unit" "workloads" {
  name      = "Workloads"
  parent_id = aws_organizations_organization.this.roots[0].id
}

locals {
  ou_ids = {
    security  = aws_organizations_organizational_unit.security.id
    workloads = aws_organizations_organizational_unit.workloads.id
  }
}

# ---------------------------------------------------------------------------
# Member accounts (the management account is the one running Terraform)
# ---------------------------------------------------------------------------
resource "aws_organizations_account" "member" {
  for_each = var.member_accounts

  name      = each.key
  email     = each.value.email
  parent_id = local.ou_ids[each.value.ou]

  # Creates OrganizationAccountAccessRole in the new account.
  role_name = "OrganizationAccountAccessRole"

  close_on_deletion = var.close_accounts_on_destroy

  tags = {
    Purpose = "scs-c03-lab"
    OU      = each.value.ou
  }

  # role_name / billing access can only be set at creation; changing them
  # later would force a destroy and re-create, so ignore drift.
  lifecycle {
    ignore_changes = [role_name, iam_user_access_to_billing]
  }
}
