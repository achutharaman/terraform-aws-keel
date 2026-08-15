###############################################################################
# Data sources
#
# A data source READS existing state from a provider at plan time. It is not
# managed by Terraform - it appears in state as a cached read, and Terraform
# will never create, modify or destroy it.
#
# `aws_partition` looks redundant if you have only ever worked in commercial
# AWS, but hardcoding "arn:aws:" breaks the module in GovCloud (arn:aws-us-gov)
# and China (arn:aws-cn). One data source now saves a breaking change later.
###############################################################################

data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

###############################################################################
# Locals
#
# Rule of thumb: a `variable` is an input the CALLER controls. A `local` is a
# derived value the MODULE controls. If a caller should never override it, it
# is a local. Locals are also the right home for any expression used more than
# once - they get a name, and the name documents the intent.
###############################################################################

locals {
  account_id = data.aws_caller_identity.current.account_id
  partition  = data.aws_partition.current.partition

  # The account root principal. Granting this kms:* is what keeps IAM policies
  # able to delegate access to the key. See the warning in variables.tf.
  root_arn = "arn:${local.partition}:iam::${local.account_id}:root"

  primary_alias = "alias/${var.name}"

  # Normalise: accept aliases with or without the "alias/" prefix so callers
  # cannot accidentally create "alias/alias/foo".
  #
  # toset() matters here. `for_each` over a LIST keys resources by position,
  # so removing the first element renames every subsequent resource address
  # and Terraform destroys and recreates all of them. Over a SET, each element
  # is its own key, so removing one touches exactly one resource.
  alias_names = toset(concat(
    [local.primary_alias],
    [for a in var.additional_aliases : startswith(a, "alias/") ? a : "alias/${a}"],
  ))

  description = coalesce(var.description, "KMS key: ${var.name}")

  tags = merge(var.tags, { Name = var.name })
}

###############################################################################
# Key policy
#
# `aws_iam_policy_document` is a data source that renders IAM JSON. Prefer it
# over a heredoc string for three reasons:
#   1. Terraform validates the structure at plan time - a typo in an argument
#      name is an error, where in a heredoc it is a silently-broken policy.
#   2. Interpolating a list into JSON by hand produces malformed output the
#      moment the list is empty.
#   3. `dynamic` blocks let statements appear conditionally, which string
#      concatenation cannot do cleanly.
#
# The `count` here is the escape hatch: if a caller supplies `var.policy`, we
# do not render anything and use theirs verbatim.
###############################################################################

data "aws_iam_policy_document" "this" {
  count = var.policy == null ? 1 : 0

  # WARNING: removing this statement can permanently orphan the key. AWS does
  # not treat account admins as implicitly privileged on a CMK - the key policy
  # is authoritative. A key with no valid administrator principal cannot be
  # recovered by anyone, including AWS Support.
  statement {
    sid       = "EnableIAMUserPermissions"
    effect    = "Allow"
    actions   = ["kms:*"]
    resources = ["*"]

    principals {
      type        = "AWS"
      identifiers = [local.root_arn]
    }
  }

  # `dynamic` with a 0-or-1-element list is the idiomatic way to make a whole
  # block conditional. There is no `if` in HCL.
  dynamic "statement" {
    for_each = length(var.key_administrators) > 0 ? [1] : []

    content {
      sid    = "KeyAdministrators"
      effect = "Allow"
      actions = [
        "kms:CancelKeyDeletion",
        "kms:Create*",
        "kms:Delete*",
        "kms:Describe*",
        "kms:Disable*",
        "kms:Enable*",
        "kms:Get*",
        "kms:ImportKeyMaterial",
        "kms:List*",
        "kms:Put*",
        "kms:ReplicateKey",
        "kms:Revoke*",
        "kms:RotateKeyOnDemand",
        "kms:ScheduleKeyDeletion",
        "kms:TagResource",
        "kms:Update*",
        "kms:UntagResource",
      ]
      resources = ["*"]

      principals {
        type        = "AWS"
        identifiers = var.key_administrators
      }
    }
  }

  dynamic "statement" {
    for_each = length(var.key_users) > 0 ? [1] : []

    content {
      sid    = "KeyUsers"
      effect = "Allow"
      actions = [
        "kms:Decrypt",
        "kms:DescribeKey",
        "kms:Encrypt",
        "kms:GenerateDataKey*",
        "kms:ReEncrypt*",
      ]
      resources = ["*"]

      principals {
        type        = "AWS"
        identifiers = var.key_users
      }
    }
  }

  # One statement per AWS service principal. This is what lets the audit module
  # hand CloudTrail, Config and S3 the ability to use a key they do not own -
  # without this module ever knowing those modules exist.
  dynamic "statement" {
    for_each = { for sp in var.service_principals : sp.name => sp }

    content {
      # Sid must be alphanumeric: "cloudtrail.amazonaws.com" -> "cloudtrailamazonaws".
      sid       = "AllowService${replace(statement.key, "/[^a-zA-Z0-9]/", "")}"
      effect    = "Allow"
      actions   = statement.value.actions
      resources = ["*"]

      principals {
        type        = "Service"
        identifiers = [statement.key]
      }

      # Nested dynamic. Service grants without a condition are broad - the
      # caller should almost always scope these with an ArnLike or
      # StringEquals on the calling account.
      dynamic "condition" {
        for_each = statement.value.conditions

        content {
          test     = condition.value.test
          variable = condition.value.variable
          values   = condition.value.values
        }
      }
    }
  }
}

###############################################################################
# Resources
###############################################################################

resource "aws_kms_key" "this" {
  description              = local.description
  deletion_window_in_days  = var.deletion_window_in_days
  enable_key_rotation      = var.enable_key_rotation
  rotation_period_in_days  = var.enable_key_rotation ? var.rotation_period_in_days : null
  multi_region             = var.multi_region
  key_usage                = var.key_usage
  customer_master_key_spec = var.customer_master_key_spec

  # one() unwraps a 0-or-1 element list to the value or null. Cleaner than
  # `data.aws_iam_policy_document.this[0].json`, which errors when count = 0.
  policy = coalesce(var.policy, try(one(data.aws_iam_policy_document.this).json, null))

  tags = local.tags

  lifecycle {
    # A `precondition` checks a condition that spans multiple variables, which
    # a `validation` block historically could not do. It is evaluated during
    # plan, so the failure is caught before anything is created.
    precondition {
      condition     = !var.enable_key_rotation || var.customer_master_key_spec == "SYMMETRIC_DEFAULT"
      error_message = "Automatic key rotation is only supported for symmetric encryption keys. Set enable_key_rotation = false, or use customer_master_key_spec = \"SYMMETRIC_DEFAULT\"."
    }

    precondition {
      condition     = var.customer_master_key_spec != "SYMMETRIC_DEFAULT" || var.key_usage == "ENCRYPT_DECRYPT"
      error_message = "Symmetric keys (SYMMETRIC_DEFAULT) must use key_usage = \"ENCRYPT_DECRYPT\"."
    }
  }
}

resource "aws_kms_alias" "this" {
  for_each = local.alias_names

  name          = each.value
  target_key_id = aws_kms_key.this.key_id
}
