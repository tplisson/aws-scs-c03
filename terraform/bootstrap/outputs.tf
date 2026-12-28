output "state_bucket" {
  value = aws_s3_bucket.state.id
}

output "state_bucket_arn" {
  value = aws_s3_bucket.state.arn
}

output "state_kms_key_arn" {
  value = aws_kms_key.state.arn
}

output "plan_role_arn" {
  value = module.management_roles.plan_role_arn
}

output "apply_role_arn" {
  value = module.management_roles.apply_role_arn
}
