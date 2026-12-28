module "terraform_roles" {
  source = "../modules/terraform-roles"

  name_prefix       = var.role_name_prefix
  github_repo       = var.github_repo
  apply_environment = var.apply_environment

  state_bucket_arn  = var.state_bucket_arn
  state_kms_key_arn = var.state_kms_key_arn

  apply_managed_policy_arns = var.apply_managed_policy_arns
  enable_member_boundary    = true
}
