# Organization CloudTrail

## Prerequisites

1. **Trusted access.** In the Terraform that manages your imported organization,
   add `cloudtrail.amazonaws.com` to the existing list (keep the other entries):

   ```hcl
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

   ```hcl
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

## Deploy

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
# After about 15 minutes, using Security-Tooling credentials:
aws s3 ls s3://org-cloudtrail-<security-account-id>-ap-southeast-1/AWSLogs/ --recursive | head
```
