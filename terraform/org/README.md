# Terraform: AWS Organization, accounts and initial SCPs

Creates, from the **management account**:

- the organization (all features, trusted access for the lab services, SCP/RCP/tag policies enabled)
- two OUs: `Security` and `Workloads`
- two member accounts (`security-tooling`, `workload`); with the management account that makes three
- three SCPs attached to both OUs: deny leaving the org, deny disabling CloudTrail/Config/GuardDuty/Security Hub, deny use of Regions outside an allow list

## Usage

```bash
cd terraform/org
cp terraform.tfvars.example terraform.tfvars   # edit emails and profile
aws sso login --profile mgmt                    # or your credential method
terraform init
terraform plan
terraform apply
```

Account creation takes a few minutes. Outputs list the org ID, OU IDs and member account IDs.

## Already created the org with the CLI?

Import instead of re-creating:

```bash
terraform import aws_organizations_organization.this <org-id>
terraform import 'aws_organizations_account.member["workload"]' <account-id>
```

## Caveats

- **Destroying:** by default `terraform destroy` only removes member accounts from the org; they remain open and need their own payment method. Set `close_accounts_on_destroy = true` to close them instead (closure is rate-limited and accounts linger about 90 days).
- **Emails** must be unique across all AWS accounts and cannot be reused after closure.
- **Region SCP:** keep `us-east-1` in `allowed_regions` unless you are sure. If a lab fails with an explicit deny, check this policy first.
- **State** contains emails and account IDs. Keep it out of git; move to an encrypted S3 backend if you share this.
- Lab 6.1 asks you to write SCPs yourself. Treat these as a baseline: do the lab by extending or rewriting them, and run the "break it" tests against them.
- This was written without running `terraform plan` against a live account. Run `terraform validate` and review the plan before applying.
