# Complete example.
#
# Exercises every meaningful input. This is the example CI plan-validates and
# the one to read when you want to know what the modules can actually do.
#
# COST: two customer-managed KMS keys at USD 1.00/month each. See README.md.

data "aws_caller_identity" "current" {}

# A key intended for audit-log encryption. Note that CloudTrail and Config are
# granted use of the key here, in the CALLER - the kms module has no knowledge
# of an audit module, and the audit module will take this ARN as a plain
# string input. That is D-003 in practice.
module "kms_audit" {
  source = "../../modules/kms"

  name        = "${var.name_prefix}-audit"
  description = "Encryption key for CloudTrail, Config and audit log storage"

  deletion_window_in_days = 7
  enable_key_rotation     = true
  rotation_period_in_days = 180

  additional_aliases = ["${var.name_prefix}-cloudtrail"]

  key_administrators = var.key_administrator_arns

  service_principals = [
    {
      name = "cloudtrail.amazonaws.com"
      conditions = [{
        test     = "StringEquals"
        variable = "aws:SourceAccount"
        values   = [data.aws_caller_identity.current.account_id]
      }]
    },
    {
      name    = "config.amazonaws.com"
      actions = ["kms:Decrypt", "kms:GenerateDataKey"]
      conditions = [{
        test     = "StringEquals"
        variable = "aws:SourceAccount"
        values   = [data.aws_caller_identity.current.account_id]
      }]
    },
  ]

  tags = {
    Environment = "example"
    Purpose     = "audit"
  }
}

# A general-purpose data key with a longer deletion window, as you would use
# for anything holding real data.
module "kms_data" {
  source = "../../modules/kms"

  name        = "${var.name_prefix}-data"
  description = "General-purpose data encryption key"

  deletion_window_in_days = 30
  enable_key_rotation     = true

  tags = {
    Environment = "example"
    Purpose     = "data"
  }
}
