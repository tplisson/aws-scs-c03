# Terraform bootstrap: state bucket, KMS key, GitHub OIDC and Terraform roles

Run once, in the **management account**, before CI manages anything.

## What it creates

- KMS key (rotation on) and an S3 state bucket: Block Public Access, versioning, SSE-KMS, TLS-only policy, 90-day noncurrent-version expiry, bucket-owner-enforced ownership
- Bucket and key policies that let `terraform-*` roles from *your organization only* use the state (key access only via S3)
- GitHub OIDC provider and two roles in the management account:
  - `terraform-plan`: ReadOnlyAccess, explicit deny on data reads (S3 objects, secrets, DynamoDB items) except state, can only write lock files
  - `terraform-apply`: state access plus narrow Organizations permissions; assumable only by the protected `prod` GitHub environment of your repo

## Order of operations

1. **Bootstrap (local state, SSO admin):**
   ```bash
   cd terraform/bootstrap
   cp terraform.tfvars.example terraform.tfvars   # set github_repo
   terraform init && terraform plan && terraform apply
   ```
   This needs the organization to exist already (it reads the org ID), so run `terraform/org` first, or create the org by CLI.
2. **Migrate state:** copy `backend.tf.example` to `backend.tf`, fill the bucket name, then `terraform init -migrate-state`. Do the same for `terraform/org` (it currently uses local state).
3. **Member accounts:** for each of `security-tooling` and `workload`, run `terraform/member-baseline` with that account's profile and its own `backend.hcl` key.
4. **CI:** copy `terraform/ci/terraform-org.yml.example` to `.github/workflows/`, set the role ARN variables, and create a GitHub environment named `prod` with required reviewers.

## Security notes

- Trust is pinned to audience and subject (repo plus pull-request/main for plan, repo plus environment for apply). A fork or another repo cannot assume these roles.
- In member accounts the apply role carries a permissions boundary that blocks Organizations changes and edits to the Terraform roles, OIDC provider and the boundary. It does **not** stop that role creating *other* powerful roles; treat the apply role as highly privileged and keep the `prod` environment approval in place.
- SCPs do not apply to the management account, so its apply role is limited by IAM policy alone. If apply fails on a missing permission, add the specific action, not a wildcard.
- Bootstrap itself is the one stack you run by hand with admin credentials; the roles cannot modify themselves.
- Written without a live `terraform plan`; validate and review the plan before applying.
