# Unit tests for default behaviour.
#
# `mock_provider` (Terraform 1.7+) replaces the AWS provider with a fake that
# invents plausible values for computed attributes. Nothing is created, no API
# call is made, and NO CREDENTIALS ARE REQUIRED - which is why CI can run these
# on a fork's pull request with zero AWS access.
#
# The tradeoff: mocked data sources return mocked values, so the rendered
# aws_iam_policy_document JSON is fake. Policy CONTENT is therefore not
# asserted here. That gap is covered by the integration workflow.

mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
      arn        = "arn:aws:iam::123456789012:root"
      id         = "123456789012"
    }
  }

  mock_data "aws_partition" {
    defaults = {
      partition  = "aws"
      dns_suffix = "amazonaws.com"
      id         = "aws"
    }
  }
}

variables {
  name = "unit-test-key"
}

run "defaults_are_secure_and_cheap" {
  command = plan

  assert {
    condition     = aws_kms_key.this.enable_key_rotation == true
    error_message = "Key rotation must be enabled by default."
  }

  assert {
    condition     = aws_kms_key.this.deletion_window_in_days == 7
    error_message = "Default deletion window must be the 7-day minimum; the key is billed for the whole window."
  }

  assert {
    condition     = aws_kms_key.this.multi_region == false
    error_message = "multi_region must default to false."
  }

  assert {
    condition     = aws_kms_key.this.customer_master_key_spec == "SYMMETRIC_DEFAULT"
    error_message = "Default key spec must be SYMMETRIC_DEFAULT."
  }
}

run "primary_alias_is_derived_from_name" {
  command = plan

  assert {
    condition     = contains(keys(aws_kms_alias.this), "alias/unit-test-key")
    error_message = "The primary alias must be alias/<name>."
  }

  assert {
    condition     = length(aws_kms_alias.this) == 1
    error_message = "Exactly one alias should exist when additional_aliases is empty."
  }
}

run "additional_aliases_are_normalised" {
  command = plan

  variables {
    additional_aliases = ["with-prefix-omitted", "alias/with-prefix-supplied"]
  }

  assert {
    condition     = length(aws_kms_alias.this) == 3
    error_message = "Expected the primary alias plus two additional aliases."
  }

  assert {
    condition     = contains(keys(aws_kms_alias.this), "alias/with-prefix-omitted")
    error_message = "An alias supplied without the alias/ prefix must have it added."
  }

  assert {
    condition     = contains(keys(aws_kms_alias.this), "alias/with-prefix-supplied")
    error_message = "An alias supplied with the alias/ prefix must not be double-prefixed."
  }
}

run "name_tag_is_added_and_caller_tags_preserved" {
  command = plan

  variables {
    tags = {
      Environment = "test"
      Owner       = "platform"
    }
  }

  assert {
    condition     = aws_kms_key.this.tags["Name"] == "unit-test-key"
    error_message = "A Name tag must be derived from var.name."
  }

  assert {
    condition     = aws_kms_key.this.tags["Environment"] == "test"
    error_message = "Caller-supplied tags must be preserved."
  }
}

run "rotation_period_is_nulled_when_rotation_disabled" {
  command = plan

  variables {
    enable_key_rotation = false
  }

  assert {
    condition     = aws_kms_key.this.rotation_period_in_days == null
    error_message = "rotation_period_in_days must be null when rotation is disabled, or the provider reports perpetual drift."
  }
}
