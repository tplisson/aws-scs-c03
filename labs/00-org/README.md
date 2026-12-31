# Week 0: Sandbox and Diagnostic (about 4 hours)

## Lab 0.1: Build the lab estate

### AWS Organization  

- Create a fresh AWS Organization with three Organization Units (OU): **sandbox**, **workload**, and **security-tooling** (delegated admin for security services). Use email aliases, MFA on every root user, and no long-lived IAM user keys. Use IAM Identity Center and CLI SSO profiles.

Org structure:
<!-- 
![Org structure](aws_org_ou_account_hierarchy.png) 
-->

```mermaid
flowchart TD
    root["Organization root<br/>Management account + monthly budget (100 USD)"]

    root --> sec["OU: Security"]
    root --> wl["OU: Workloads"]
    root --> sbx["OU: Sandbox"]
    root --> dec["OU: Decommissioned"]

    sec --> sectool(["Security-Tooling"])
    sec --> logging(["Log-Archive"])

    wl --> w01(["Workload01"])
    wl --> apac["OU: APAC"]
    wl --> emea["OU: EMEA"]
    wl --> nam["OU: NAM"]

    apac --> apac01["workload-APAC-01"]
    emea --> emea01["workload-EAMA-01"]
    nam --> nam01["workload-NAM-01"]

    sbx --> sb01(["Sandbox01"])
    sbx --> sb02(["Sandbox02"])

    classDef ou fill:#EEEDFE,stroke:#534AB7,color:#26215C
    classDef acct fill:#E1F5EE,stroke:#0F6E56,color:#04342C
    class sec,wl,sbx,dec,apac,emea,nam ou
    class sectool,logging,w01,sb01,sb02,apac01,emea01,nam01 acct

```

<br/>

Terraform code:
```hcl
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
```

<br/>

- In the management account, set a Budgets alert at a threshold you are comfortable with, plus an alert on forecasted spend.

Terraform code:
```hcl
resource "aws_budgets_budget" "all_monthly" {
  name              = "budget-all-monthly"
  budget_type       = "COST"
  limit_amount      = "100"
  limit_unit        = "USD"
  time_period_end   = "2086-12-31_00:00"
  time_period_start = "2026-12-01_00:00"
  time_unit         = "MONTHLY"

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 80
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
```

<br/>

- Pick one or two Regions for all work. You will enforce this with an SCP later (Lab 6.1).

`versions.tf`
```hcl
provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}
```

`variables.tf`
```hcl
variable "aws_region" {
  description = "Region for the Organizations API endpoint."
  type        = string
  default     = "ap-southeast-1"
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
```

`terraform.tfvars`
```hcl
allowed_regions           = ["us-east-1", "ap-southeast-1", "ap-southeast-2"]
```

<br/>

- Keep everything in IaC where practical (CloudFormation or Terraform) so teardown is one command.

Terraform files here:
  - [main.tf](main.tf)
  - [terraform.tfvars.example](terraform.tfvars.example)
  - [variables.tf](variables.tf)
  - [versions.tf](versions.tf)

<br/><br/>

## Diagnostic  

Take a timed set of official practice questions (AWS Skill Builder publishes an official SCS-C03 practice question set) **cold**. Record the score per domain in [../progress-tracker.md](../progress-tracker.md). Do not study for it; the result tells you which weeks to shorten.

<br/><br/>

### AWS CLI & Terraform credentials   

Login with SSO profile `terraform`:
```sh
aws sso login --profile terraform

terraform plan
```

Log out everywhere: 
```sh
aws sso logout
```


SSO settings in `~/.aws/config`
```sh
[sso-session example]
sso_start_url = https://example.awsapps.com/start
sso_region = ap-southeast-1
sso_registration_scopes = sso:account:access

[profile terraform]
sso_session = example
sso_account_id = 111111111111
sso_role_name = AdministratorAccess
region = ap-southeast-1
```

`versions.tf`
```hcl
provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}
```

`terraform.tfvars`
```hcl
aws_profile = "terraform"
```


