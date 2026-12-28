# ---------------------------------------------------------------------------
# Initial SCPs, attached to the Security and Workloads OUs.
#
# Notes:
# - SCPs never apply to the management account.
# - The default FullAWSAccess SCP stays attached; these are deny-list guardrails.
# - Deliberately NOT included: a "deny root user" SCP. It would block the
#   privileged root sessions used in Lab 6.2 (centralized root access).
# ---------------------------------------------------------------------------

resource "aws_organizations_policy" "deny_leave_org" {
  name        = "deny-leave-organization"
  description = "Member accounts cannot leave the organization."
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "DenyLeaveOrganization"
      Effect   = "Deny"
      Action   = "organizations:LeaveOrganization"
      Resource = "*"
    }]
  })
}

resource "aws_organizations_policy" "deny_disable_security" {
  name        = "deny-disable-security-services"
  description = "Protect CloudTrail, Config, GuardDuty and Security Hub from being switched off."
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "DenyDisablingSecurityServices"
      Effect = "Deny"
      Action = [
        "cloudtrail:StopLogging",
        "cloudtrail:DeleteTrail",
        "config:StopConfigurationRecorder",
        "config:DeleteConfigurationRecorder",
        "config:DeleteDeliveryChannel",
        "guardduty:DeleteDetector",
        "guardduty:DisassociateFromAdministratorAccount",
        "guardduty:DisassociateFromMasterAccount",
        "securityhub:DisableSecurityHub",
      ]
      Resource = "*"
    }]
  })
}

resource "aws_organizations_policy" "region_restriction" {
  count = var.enable_region_restriction ? 1 : 0

  name        = "deny-outside-allowed-regions"
  description = "Deny requests to Regions outside the allow list, except for global services."
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "DenyOutsideAllowedRegions"
      Effect = "Deny"
      # Global / us-east-1-endpoint services that must stay usable.
      NotAction = [
        "account:*",
        "artifact:*",
        "billing:*",
        "budgets:*",
        "ce:*",
        "cloudfront:*",
        "cur:*",
        "globalaccelerator:*",
        "health:*",
        "iam:*",
        "identitystore:*",
        "organizations:*",
        "payments:*",
        "pricing:*",
        "route53:*",
        "route53domains:*",
        "shield:*",
        "sso:*",
        "sso-directory:*",
        "sts:*",
        "support:*",
        "tax:*",
        "trustedadvisor:*",
        "waf:*",
        "wafv2:*",
      ]
      Resource = "*"
      Condition = {
        StringNotEquals = {
          "aws:RequestedRegion" = var.allowed_regions
        }
      }
    }]
  })
}

locals {
  scp_ids = merge(
    {
      deny_leave_org        = aws_organizations_policy.deny_leave_org.id
      deny_disable_security = aws_organizations_policy.deny_disable_security.id
    },
    var.enable_region_restriction ? { region_restriction = aws_organizations_policy.region_restriction[0].id } : {}
  )

  scp_attachments = {
    for pair in setproduct(keys(local.scp_ids), keys(local.ou_ids)) :
    "${pair[0]}-${pair[1]}" => {
      policy_id = local.scp_ids[pair[0]]
      target_id = local.ou_ids[pair[1]]
    }
  }
}

resource "aws_organizations_policy_attachment" "scp" {
  for_each = local.scp_attachments

  policy_id = each.value.policy_id
  target_id = each.value.target_id
}
