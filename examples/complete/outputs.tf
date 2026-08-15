output "audit_kms_key_arn" {
  description = "ARN of the audit encryption key."
  value       = module.kms_audit.key_arn
}

output "audit_kms_alias_names" {
  description = "All aliases attached to the audit key."
  value       = module.kms_audit.alias_names
}

output "audit_kms_policy_json" {
  description = "Rendered key policy for the audit key. Useful for verifying service principal grants."
  value       = module.kms_audit.policy_json
}

output "data_kms_key_arn" {
  description = "ARN of the general-purpose data key."
  value       = module.kms_data.key_arn
}
