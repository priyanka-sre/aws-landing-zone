output "organization_id" {
  description = "ID of the AWS organization"
  value       = aws_organizations_organization.this.id
}

output "organizational_unit_ids" {
  description = "OU IDs by name"
  value       = { for name, ou in aws_organizations_organizational_unit.this : name => ou.id }
}

output "account_ids" {
  description = "Member account IDs by name"
  value       = { for name, account in aws_organizations_account.this : name => account.id }
}
