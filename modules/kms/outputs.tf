# D-007: every module outputs the ID and ARN of everything it creates, whether
# or not a current consumer needs it. Adding an output later is a non-breaking
# change; discovering you need one mid-refactor is friction.

output "key_id" {
  description = "The globally unique identifier for the KMS key."
  value       = aws_kms_key.this.key_id
}

output "key_arn" {
  description = "The ARN of the KMS key. This is the value other modules consume as kms_key_arn."
  value       = aws_kms_key.this.arn
}

output "primary_alias_name" {
  description = "The primary alias for the key, in the form alias/<name>."
  value       = local.primary_alias
}

output "primary_alias_arn" {
  description = "The ARN of the primary alias."
  value       = aws_kms_alias.this[local.primary_alias].arn
}

output "alias_names" {
  description = "All alias names attached to the key, including the primary alias."
  value       = sort(tolist(local.alias_names))
}

output "alias_arns" {
  description = "Map of alias name to alias ARN."
  value       = { for k, v in aws_kms_alias.this : k => v.arn }
}

output "policy_json" {
  description = "The effective key policy document, rendered. Useful for debugging and for asserting on in tests."
  value       = aws_kms_key.this.policy
}

output "rotation_enabled" {
  description = "Whether automatic key rotation is enabled."
  value       = aws_kms_key.this.enable_key_rotation
}
