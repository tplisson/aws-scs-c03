# GitHub Actions OIDC provider + least-privilege plan/apply roles.
# Assumes the standard "aws" partition.

data "aws_caller_identity" "current" {}

locals {
  account_id       = data.aws_caller_identity.current.account_id
  plan_name        = "${var.name_prefix}-plan"
  apply_name       = "${var.name_prefix}-apply"
  boundary_name    = "${var.name_prefix}-boundary"
  boundary_arn     = "arn:aws:iam::${local.account_id}:policy/${local.boundary_name}"
  oidc_host        = "token.actions.githubusercontent.com"
  oidc_arn         = var.create_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : "arn:aws:iam::${local.account_id}:oidc-provider/${local.oidc_host}"
  state_object_arn = "${var.state_bucket_arn}/*"
}

resource "aws_iam_openid_connect_provider" "github" {
  count = var.create_oidc_provider ? 1 : 0

  url            = "https://${local.oidc_host}"
  client_id_list = ["sts.amazonaws.com"]
}

# ---------------------------------------------------------------------------
# Trust policies: pinned to audience AND subject (repo / environment)
# ---------------------------------------------------------------------------
data "aws_iam_policy_document" "plan_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.oidc_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "${local.oidc_host}:sub"
      values = [
        "repo:${var.github_repo}:pull_request",
        "repo:${var.github_repo}:ref:refs/heads/main",
      ]
    }
  }
}

data "aws_iam_policy_document" "apply_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.oidc_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:sub"
      values   = ["repo:${var.github_repo}:environment:${var.apply_environment}"]
    }
  }
}

# ---------------------------------------------------------------------------
# Plan role: read-only, cannot read data, can only touch lock files in state
# ---------------------------------------------------------------------------
data "aws_iam_policy_document" "plan_state" {
  statement {
    sid       = "StateList"
    actions   = ["s3:ListBucket", "s3:GetBucketLocation"]
    resources = [var.state_bucket_arn]
  }

  statement {
    sid       = "StateRead"
    actions   = ["s3:GetObject"]
    resources = [local.state_object_arn]
  }

  statement {
    sid       = "LockFileOnly"
    actions   = ["s3:PutObject", "s3:DeleteObject"]
    resources = ["${var.state_bucket_arn}/*.tflock"]
  }

  statement {
    sid       = "StateKey"
    actions   = ["kms:Decrypt", "kms:Encrypt", "kms:GenerateDataKey", "kms:DescribeKey"]
    resources = [var.state_kms_key_arn]
  }

  # ReadOnlyAccess includes data-plane reads. Remove them (except state).
  statement {
    sid    = "DenyDataReads"
    effect = "Deny"
    actions = [
      "s3:GetObject",
      "s3:GetObjectVersion",
      "secretsmanager:GetSecretValue",
      "dynamodb:GetItem",
      "dynamodb:BatchGetItem",
      "dynamodb:Query",
      "dynamodb:Scan",
    ]
    not_resources = [local.state_object_arn]
  }
}

resource "aws_iam_role" "plan" {
  name                 = local.plan_name
  description          = "Terraform plan (read-only) for GitHub Actions pull requests"
  assume_role_policy   = data.aws_iam_policy_document.plan_trust.json
  max_session_duration = var.max_session_duration
}

resource "aws_iam_role_policy_attachment" "plan_readonly" {
  role       = aws_iam_role.plan.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

resource "aws_iam_role_policy" "plan_state" {
  name   = "state-access-and-data-read-deny"
  role   = aws_iam_role.plan.id
  policy = data.aws_iam_policy_document.plan_state.json
}

# ---------------------------------------------------------------------------
# Apply role: scoped by what the caller passes in
# ---------------------------------------------------------------------------
data "aws_iam_policy_document" "apply_state" {
  statement {
    sid       = "StateList"
    actions   = ["s3:ListBucket", "s3:GetBucketLocation"]
    resources = [var.state_bucket_arn]
  }

  statement {
    sid       = "StateReadWrite"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = [local.state_object_arn]
  }

  statement {
    sid       = "StateKey"
    actions   = ["kms:Decrypt", "kms:Encrypt", "kms:GenerateDataKey", "kms:DescribeKey"]
    resources = [var.state_kms_key_arn]
  }
}

data "aws_iam_policy_document" "boundary" {
  statement {
    sid       = "AllowEverythingElse"
    actions   = ["*"]
    resources = ["*"]
  }

  statement {
    sid    = "DenyOrganizationChanges"
    effect = "Deny"
    actions = [
      "organizations:Create*",
      "organizations:Delete*",
      "organizations:Update*",
      "organizations:Move*",
      "organizations:Remove*",
      "organizations:Attach*",
      "organizations:Detach*",
      "organizations:Enable*",
      "organizations:Disable*",
      "organizations:Register*",
      "organizations:Deregister*",
      "organizations:Invite*",
      "organizations:LeaveOrganization",
      "organizations:CloseAccount",
      "organizations:PutResourcePolicy",
    ]
    resources = ["*"]
  }

  statement {
    sid    = "ProtectTerraformRoles"
    effect = "Deny"
    actions = [
      "iam:DeleteRole",
      "iam:UpdateRole",
      "iam:UpdateRoleDescription",
      "iam:UpdateAssumeRolePolicy",
      "iam:PutRolePolicy",
      "iam:DeleteRolePolicy",
      "iam:AttachRolePolicy",
      "iam:DetachRolePolicy",
      "iam:PutRolePermissionsBoundary",
      "iam:DeleteRolePermissionsBoundary",
    ]
    resources = ["arn:aws:iam::${local.account_id}:role/${var.name_prefix}-*"]
  }

  statement {
    sid    = "ProtectOidcProviderAndBoundary"
    effect = "Deny"
    actions = [
      "iam:DeleteOpenIDConnectProvider",
      "iam:UpdateOpenIDConnectProviderThumbprint",
      "iam:AddClientIDToOpenIDConnectProvider",
      "iam:RemoveClientIDFromOpenIDConnectProvider",
      "iam:DeletePolicy",
      "iam:CreatePolicyVersion",
      "iam:DeletePolicyVersion",
      "iam:SetDefaultPolicyVersion",
    ]
    resources = [
      "arn:aws:iam::${local.account_id}:oidc-provider/${local.oidc_host}",
      local.boundary_arn,
    ]
  }
}

resource "aws_iam_policy" "boundary" {
  count = var.enable_member_boundary ? 1 : 0

  name        = local.boundary_name
  description = "Permissions boundary for the Terraform apply role"
  policy      = data.aws_iam_policy_document.boundary.json
}

resource "aws_iam_role" "apply" {
  name                 = local.apply_name
  description          = "Terraform apply for protected GitHub Actions environment"
  assume_role_policy   = data.aws_iam_policy_document.apply_trust.json
  max_session_duration = var.max_session_duration
  permissions_boundary = var.enable_member_boundary ? aws_iam_policy.boundary[0].arn : null
}

resource "aws_iam_role_policy" "apply_state" {
  name   = "state-access"
  role   = aws_iam_role.apply.id
  policy = data.aws_iam_policy_document.apply_state.json
}

resource "aws_iam_role_policy" "apply_custom" {
  count = var.apply_policy_json == null ? 0 : 1

  name   = "stack-permissions"
  role   = aws_iam_role.apply.id
  policy = var.apply_policy_json
}

resource "aws_iam_role_policy_attachment" "apply_managed" {
  for_each = toset(var.apply_managed_policy_arns)

  role       = aws_iam_role.apply.name
  policy_arn = each.value
}
