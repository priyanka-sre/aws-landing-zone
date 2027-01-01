output "organization_id" {
  description = "ID of the AWS organization"
  value       = module.organization.organization_id
}

output "account_ids" {
  description = "Member account IDs by name"
  value       = module.organization.account_ids
}

output "log_bucket" {
  description = "Audit log bucket"
  value       = module.logging.bucket_name
}
