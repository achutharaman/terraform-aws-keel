###############################################################################
# Required
###############################################################################

variable "name" {
  description = "Short name for the key. Used for the primary alias (alias/<name>) and the Name tag. Do not include the \"alias/\" prefix."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9/_-]+$", var.name))
    error_message = "name may contain only alphanumerics, hyphens, underscores and forward slashes."
  }

  validation {
    condition     = !startswith(var.name, "alias/")
    error_message = "Do not include the \"alias/\" prefix in name; the module adds it."
  }

  validation {
    condition     = !startswith(lower(var.name), "aws/")
    error_message = "The \"aws/\" alias namespace is reserved for AWS-managed keys."
  }

  validation {
    condition     = length(var.name) <= 250
    error_message = "name must be 250 characters or fewer (KMS alias limit is 256 including the \"alias/\" prefix)."
  }
}

###############################################################################
# Key configuration
###############################################################################

variable "description" {
  description = "Description applied to the key. Defaults to \"KMS key: <name>\"."
  type        = string
  default     = null
}

variable "deletion_window_in_days" {
  description = "Waiting period before a scheduled key deletion completes, in days. NOTE: the key is still billed for the entire window, so a longer window costs more after teardown. Minimum 7, maximum 30."
  type        = number
  default     = 7

  validation {
    condition     = var.deletion_window_in_days >= 7 && var.deletion_window_in_days <= 30
    error_message = "deletion_window_in_days must be between 7 and 30."
  }
}

variable "enable_key_rotation" {
  description = "Enable automatic annual rotation of the key material. Only valid for symmetric encryption keys."
  type        = bool
  default     = true
}

variable "rotation_period_in_days" {
  description = "Number of days between automatic rotations. Ignored when enable_key_rotation is false."
  type        = number
  default     = 365

  validation {
    condition     = var.rotation_period_in_days >= 90 && var.rotation_period_in_days <= 2560
    error_message = "rotation_period_in_days must be between 90 and 2560."
  }
}

variable "multi_region" {
  description = "Create a multi-Region primary key. Cannot be changed after creation - flipping this forces replacement of the key and permanently loses access to anything encrypted under it."
  type        = bool
  default     = false
}

variable "key_usage" {
  description = "Intended use of the key: ENCRYPT_DECRYPT, SIGN_VERIFY, or GENERATE_VERIFY_MAC."
  type        = string
  default     = "ENCRYPT_DECRYPT"

  validation {
    condition     = contains(["ENCRYPT_DECRYPT", "SIGN_VERIFY", "GENERATE_VERIFY_MAC"], var.key_usage)
    error_message = "key_usage must be one of ENCRYPT_DECRYPT, SIGN_VERIFY, GENERATE_VERIFY_MAC."
  }
}

variable "customer_master_key_spec" {
  description = "Key material specification. SYMMETRIC_DEFAULT is correct for almost all encryption-at-rest use cases."
  type        = string
  default     = "SYMMETRIC_DEFAULT"

  validation {
    condition = contains([
      "SYMMETRIC_DEFAULT",
      "RSA_2048", "RSA_3072", "RSA_4096",
      "ECC_NIST_P256", "ECC_NIST_P384", "ECC_NIST_P521", "ECC_SECG_P256K1",
      "HMAC_224", "HMAC_256", "HMAC_384", "HMAC_512",
    ], var.customer_master_key_spec)
    error_message = "customer_master_key_spec is not a valid KMS key spec."
  }
}

###############################################################################
# Aliases
###############################################################################

variable "additional_aliases" {
  description = "Extra aliases for the key, beyond the automatic alias/<name>. The \"alias/\" prefix is added if omitted."
  type        = list(string)
  default     = []
}

###############################################################################
# Access
###############################################################################

variable "key_administrators" {
  description = "IAM principal ARNs granted key administration (but not use). Typically roles, not users."
  type        = list(string)
  default     = []
}

variable "key_users" {
  description = "IAM principal ARNs granted cryptographic use of the key (Encrypt, Decrypt, GenerateDataKey)."
  type        = list(string)
  default     = []
}

variable "service_principals" {
  description = <<-EOT
    AWS service principals granted use of the key, each optionally scoped by
    conditions. This is how other modules in this suite - CloudTrail, Config,
    S3 - get access without this module depending on them.

    Example:

      service_principals = [{
        name = "cloudtrail.amazonaws.com"
        conditions = [{
          test     = "StringEquals"
          variable = "aws:SourceAccount"
          values   = ["123456789012"]
        }]
      }]
  EOT

  type = list(object({
    name = string
    # optional() supplies a default when the caller omits the attribute, so a
    # caller can pass just { name = "..." } and get sane actions.
    actions = optional(list(string), [
      "kms:Decrypt",
      "kms:DescribeKey",
      "kms:Encrypt",
      "kms:GenerateDataKey*",
      "kms:ReEncrypt*",
    ])
    conditions = optional(list(object({
      test     = string
      variable = string
      values   = list(string)
    })), [])
  }))

  default = []

  validation {
    condition     = alltrue([for sp in var.service_principals : endswith(sp.name, ".amazonaws.com")])
    error_message = "Each service_principals entry must be an AWS service principal ending in .amazonaws.com."
  }

  validation {
    condition     = length(distinct([for sp in var.service_principals : sp.name])) == length(var.service_principals)
    error_message = "service_principals contains duplicate names; each service principal may appear only once."
  }
}

variable "policy" {
  description = "Complete key policy JSON, replacing the generated policy entirely. DANGEROUS: a policy without a valid administrator principal permanently orphans the key - not even AWS Support can recover it. Leave null unless you know exactly why you need this."
  type        = string
  default     = null
}

###############################################################################
# Tagging
###############################################################################

variable "tags" {
  description = "Tags applied to the key. A Name tag is added automatically from var.name."
  type        = map(string)
  default     = {}
}
