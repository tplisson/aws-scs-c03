# Organization CloudTrail

## Architecture

This architecture records management API activity from **every account in your AWS Organization** and stores it centrally, away from most of the accounts being audited.

- **Trail:** a multi-region organization trail in the management account records management events from all accounts.
- **Storage:** logs go to a versioned S3 bucket in Security-Tooling, with public access blocked and TLS required.
- **Encryption and integrity:** a customer managed KMS key encrypts the logs, and log file validation detects tampering.
- **Auditing:** a second bucket records access to the log bucket.
- **Retention:** logs expire after 365 days by default.
- **SCP:** `protect-log-buckets` is attached to Security-Tooling and protects the logs even from most admins there.
  - It denies changes to bucket policies, versioning, lifecycle and Object Lock, and deletion of buckets or objects.
  - It also denies disabling the KMS key, scheduling its deletion, changing its policy or turning off rotation.
  - Only the SSO `AdministratorAccess` role is exempt. AWS service principals, such as CloudTrail, aren't affected by SCPs.

**Optional extras**:
- **Object Lock:** set `object_lock_days = 30` to protect new logs from early deletion. It's off by default because you can't disable Object Lock once it's on, and it makes teardown harder. Governance mode can still be bypassed by anyone with that permission.
- **CloudWatch Logs:** add it when you practice metric filters and alarms for the exam. For simple alerts, EventBridge rules on CloudTrail events are a cheaper start.

> [!NOTE]  
> Cost stays low by logging only management events and expiring logs after a retention period (365 days by default). The main trade-offs are no data events, no real-time alerting and no cross-region copy. In production, you would typically move the log bucket to a separate **Log Archive** account and consider Object Lock and CloudWatch Logs or EventBridge alerting.  

<br/>

```mermaid
flowchart LR
    subgraph member["Member account: Workload01"]
        activity["API activity<br/>management events"]
    end

    subgraph mgmt["Management account"]
        trail["Organization trail: org-trail<br/>multi-region, log file validation"]
        scp["SCP: protect-log-buckets<br/>exempts SSO AdministratorAccess"]
    end

    subgraph sec["Security-Tooling account"]
        kms["KMS key: alias/org-cloudtrail<br/>rotation enabled"]
        logs[("Log bucket: org-cloudtrail-ACCOUNT-REGION<br/>versioned, SSE-KMS, TLS only<br/>expiry: log_retention_days")]
        access[("Access log bucket<br/>versioned, SSE-S3, TLS only<br/>90-day expiry")]
        lock["Object Lock: GOVERNANCE<br/>only if object_lock_days > 0"]
    end

    activity -->|recorded by| trail
    trail -->|delivers logs| logs
    trail -->|encrypts with| kms
    logs -->|server access logs| access
    lock -.->|optional retention| logs
    scp -.->|attached to account, denies changes to| sec

    classDef memberc fill:#EEEDFE,stroke:#534AB7,color:#26215C
    classDef trailc fill:#E6F1FB,stroke:#185FA5,color:#042C53
    classDef keyc fill:#FAEEDA,stroke:#854F0B,color:#412402
    classDef bucket fill:#E1F5EE,stroke:#0F6E56,color:#04342C
    classDef control fill:#FAECE7,stroke:#993C1D,color:#4A1B0C
    classDef optional fill:#F1EFE8,stroke:#5F5E5A,color:#2C2C2A,stroke-dasharray:5 5
    class activity memberc
    class trail trailc
    class kms keyc
    class logs,access bucket
    class scp control
    class lock optional

    style mgmt fill:#F4F8FD,stroke:#185FA5,color:#042C53
    style sec fill:#F3FBF8,stroke:#0F6E56,color:#04342C
    style member fill:#F8F7FE,stroke:#534AB7,color:#26215C
```

## Prerequisites

1. **Trusted access.** In the Terraform that manages your imported organization,
   add `cloudtrail.amazonaws.com` to the existing list (keep the other entries):

   ```terraform
   resource "aws_organizations_organization" "this" {
     feature_set                   = "ALL"
     aws_service_access_principals = [
       "sso.amazonaws.com", # IAM Identity Center
       "cloudtrail.amazonaws.com",
     ]
     enabled_policy_types = ["SERVICE_CONTROL_POLICY"]
   }
   ```

2. **Security-Tooling account.** If it does not exist yet, add it next to your
   other accounts and apply (`aws_organizations_organizational_unit.security`
   must match the name you use for the Security OU):

   ```terraform
   resource "aws_organizations_account" "security_tooling" {
     name      = "Security-Tooling"
     email     = "you+security-tooling@example.com" # must be unused
     parent_id = aws_organizations_organizational_unit.security.id
     role_name = "OrganizationAccountAccessRole"

     lifecycle {
       ignore_changes = [role_name]
     }
   }
   ```

   An invited (not created) account has no `OrganizationAccountAccessRole`;
   create it manually or set `security_role_name`.

## CloudTrail Organization trail in Management Account



## Org Trail S3 bucket in Security-Tooling / Log-Archive Account

<details><summary>S3 Bucket Terraform config</summary><p>

```terraform
# ---------- S3 bucket (Security-Tooling) ----------

resource "aws_s3_bucket" "trail" {
  #checkov:skip=CKV2_AWS_62:No consumer for object notifications
  #checkov:skip=CKV_AWS_144:Replication not justified for a lab (cost)
  provider = aws.security
  bucket   = local.bucket_name
}

resource "aws_s3_bucket_public_access_block" "trail" {
  provider                = aws.security
  bucket                  = aws_s3_bucket.trail.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "trail" {
  provider = aws.security
  bucket   = aws_s3_bucket.trail.id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_versioning" "trail" {
  provider = aws.security
  bucket   = aws_s3_bucket.trail.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "trail" {
  provider = aws.security
  bucket   = aws_s3_bucket.trail.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.trail.arn
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "trail" {
  provider   = aws.security
  bucket     = aws_s3_bucket.trail.id
  depends_on = [aws_s3_bucket_versioning.trail]

  rule {
    id     = "expire-logs"
    status = "Enabled"
    filter {}
    expiration {
      days = var.log_retention_days
    }
    noncurrent_version_expiration {
      noncurrent_days = 90
    }
    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}
```

---

</p></details>

<details><summary>S3 Bucket policy</summary><p>

```json
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Sid": "CloudTrailAclCheck",
            "Effect": "Allow",
            "Principal": {
                "Service": "cloudtrail.amazonaws.com"
            },
            "Action": "s3:GetBucketAcl",
            "Resource": "arn:aws:s3:::org-cloudtrail-222222222222-ap-southeast-1",
            "Condition": {
                "StringEquals": {
                    "aws:SourceArn": "arn:aws:cloudtrail:ap-southeast-1:111111111111:trail/org-trail"
                }
            }
        },
        {
            "Sid": "CloudTrailWrite",
            "Effect": "Allow",
            "Principal": {
                "Service": "cloudtrail.amazonaws.com"
            },
            "Action": "s3:PutObject",
            "Resource": [
                "arn:aws:s3:::org-cloudtrail-222222222222-ap-southeast-1/AWSLogs/o-91qijvpnvt/*",
                "arn:aws:s3:::org-cloudtrail-222222222222-ap-southeast-1/AWSLogs/111111111111/*"
            ],
            "Condition": {
                "StringEquals": {
                    "aws:SourceArn": "arn:aws:cloudtrail:ap-southeast-1:111111111111:trail/org-trail",
                    "s3:x-amz-acl": "bucket-owner-full-control"
                }
            }
        },
        {
            "Sid": "DenyInsecureTransport",
            "Effect": "Deny",
            "Principal": "*",
            "Action": "s3:*",
            "Resource": [
                "arn:aws:s3:::org-cloudtrail-222222222222-ap-southeast-1/*",
                "arn:aws:s3:::org-cloudtrail-222222222222-ap-southeast-1"
            ],
            "Condition": {
                "Bool": {
                    "aws:SecureTransport": "false"
                }
            }
        }
    ]
}
```

---

</p></details>


<details><summary>KMS Key Policy</summary><p>

```json
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Sid": "SecurityAccountAdmin",
            "Effect": "Allow",
            "Principal": {
                "AWS": "arn:aws:iam::222222222222:root"
            },
            "Action": "kms:*",
            "Resource": "*"
        },
        {
            "Sid": "CloudTrailEncrypt",
            "Effect": "Allow",
            "Principal": {
                "Service": "cloudtrail.amazonaws.com"
            },
            "Action": "kms:GenerateDataKey*",
            "Resource": "*",
            "Condition": {
                "StringEquals": {
                    "kms:EncryptionContext:aws:cloudtrail:arn": "arn:aws:cloudtrail:ap-southeast-1:111111111111:trail/org-trail",
                    "aws:SourceArn": "arn:aws:cloudtrail:ap-southeast-1:111111111111:trail/org-trail"
                }
            }
        },
        {
            "Sid": "CloudTrailDescribe",
            "Effect": "Allow",
            "Principal": {
                "Service": "cloudtrail.amazonaws.com"
            },
            "Action": "kms:DescribeKey",
            "Resource": "*",
            "Condition": {
                "StringEquals": {
                    "aws:SourceArn": "arn:aws:cloudtrail:ap-southeast-1:111111111111:trail/org-trail"
                }
            }
        }
    ]
}
```

---

</p></details>

## Deployment

Terraform files here:
  - [main.tf](main.tf)
  - [access_logs.tf](access_logs.tf)
  - [object_lock.tf](object_lock.tf)
  - [outputs.tf](outputs.tf)
  - [scp.tf](scp.tf)
  - [terraform.tfvars.example](terraform.tfvars.example)
  - [variables.tf](variables.tf)
  - [versions.tf](versions.tf)

Run with management account credentials that may assume the role above
(IAM Identity Center admin session, not root).

```bash
aws sso login --profile <mgmt-profile>
export AWS_PROFILE=<mgmt-profile>
cp terraform.tfvars.example terraform.tfvars   # set the account ID
terraform init
terraform plan
terraform apply
```

## Verify

```bash
aws cloudtrail get-trail-status --name org-trail --region ap-southeast-1
```
```bash
# After about 15 minutes, using Security-Tooling credentials:
aws s3 ls s3://org-cloudtrail-<security-account-id>-ap-southeast-1/AWSLogs/ --recursive | head
```

Check SCP policy:
```bash
aws s3api put-bucket-versioning \
  --bucket org-cloudtrail-<security-account-id>-ap-southeast-1 \
  --versioning-configuration Status=Enabled \
  --profile <your-profile>   # other than security
```
```bash
aws kms disable-key-rotation \
  --key-id "arn:aws:kms:ap-southeast-1:<security-account-id>:key/<kms-arn>" \
  --region ap-southeast-1 \
  --profile <your-profile>   # other than security
```