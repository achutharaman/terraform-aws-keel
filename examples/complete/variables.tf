variable "region" {
  description = "AWS region to deploy the example into."
  type        = string
  default     = "us-east-1"
}

variable "name_prefix" {
  description = "Prefix for resource names, to avoid collisions if the example is applied more than once."
  type        = string
  default     = "baseline-full"
}

variable "key_administrator_arns" {
  description = "IAM principal ARNs to grant KMS key administration. Leave empty to rely on the account root statement only."
  type        = list(string)
  default     = []
}
