output "organization_id" {
  value = aws_organizations_organization.this.id
}

output "management_account_id" {
  value = aws_organizations_organization.this.master_account_id
}

output "root_id" {
  value = aws_organizations_organization.this.roots[0].id
}

output "ou_ids" {
  value = local.ou_ids
}

output "member_account_ids" {
  value = { for name, acct in aws_organizations_account.member : name => acct.id }
}
