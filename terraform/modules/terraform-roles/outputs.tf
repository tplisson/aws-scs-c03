output "plan_role_arn" {
  value = aws_iam_role.plan.arn
}

output "apply_role_arn" {
  value = aws_iam_role.apply.arn
}

output "oidc_provider_arn" {
  value = local.oidc_arn
}

output "boundary_policy_arn" {
  value = var.enable_member_boundary ? aws_iam_policy.boundary[0].arn : null
}
