# Protect the log buckets in Security-Tooling.
# Created from the management account (default provider).

data "aws_iam_policy_document" "protect_log_buckets" {
  statement {
    sid    = "ProtectLogBuckets"
    effect = "Deny"
    actions = [
      "s3:PutBucketPolicy",
      "s3:DeleteBucketPolicy",
      "s3:PutBucketVersioning",
      "s3:PutLifecycleConfiguration",
      "s3:PutBucketObjectLockConfiguration",
      "s3:BypassGovernanceRetention",
      "s3:DeleteBucket",
      "s3:DeleteObject",
      "s3:DeleteObjectVersion",
    ]
    resources = [
      aws_s3_bucket.trail.arn,
      "${aws_s3_bucket.trail.arn}/*",
      aws_s3_bucket.access_logs.arn,
      "${aws_s3_bucket.access_logs.arn}/*",
    ]

    condition {
      test     = "ArnNotLike"
      variable = "aws:PrincipalArn"
      values = [
        "arn:aws:iam::${var.security_account_id}:role/aws-reserved/sso.amazonaws.com/*AWSReservedSSO_AdministratorAccess_*",
      ]
    }
  }

  statement {
    sid    = "ProtectLogKey"
    effect = "Deny"
    actions = [
      "kms:DisableKey",
      "kms:ScheduleKeyDeletion",
      "kms:PutKeyPolicy",
      "kms:DisableKeyRotation",
    ]
    resources = [aws_kms_key.trail.arn]

    condition {
      test     = "ArnNotLike"
      variable = "aws:PrincipalArn"
      values = [
        "arn:aws:iam::${var.security_account_id}:role/aws-reserved/sso.amazonaws.com/*AWSReservedSSO_AdministratorAccess_*",
      ]
    }
  }
}

resource "aws_organizations_policy" "protect_log_buckets" {
  name        = "protect-log-buckets"
  description = "Only the SSO admin role may change or delete the log buckets and key"
  type        = "SERVICE_CONTROL_POLICY"
  content     = data.aws_iam_policy_document.protect_log_buckets.json
}

resource "aws_organizations_policy_attachment" "protect_log_buckets" {
  policy_id = aws_organizations_policy.protect_log_buckets.id
  target_id = var.security_account_id

  depends_on = [
    aws_s3_bucket_policy.trail,
    aws_s3_bucket_policy.access_logs,
    aws_s3_bucket_versioning.trail,
    aws_s3_bucket_versioning.access_logs,
    aws_s3_bucket_lifecycle_configuration.trail,
    aws_s3_bucket_lifecycle_configuration.access_logs,
  ]
}
