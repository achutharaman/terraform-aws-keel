output "kms_key_arn" {
  description = "ARN of the general-purpose KMS key."
  value       = module.kms.key_arn
}

output "kms_key_id" {
  description = "ID of the general-purpose KMS key."
  value       = module.kms.key_id
}

output "kms_alias_name" {
  description = "Primary alias of the general-purpose KMS key."
  value       = module.kms.primary_alias_name
}
