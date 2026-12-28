output "plan_role_arn" {
  value = module.terraform_roles.plan_role_arn
}

output "apply_role_arn" {
  value = module.terraform_roles.apply_role_arn
}

output "boundary_policy_arn" {
  value = module.terraform_roles.boundary_policy_arn
}
