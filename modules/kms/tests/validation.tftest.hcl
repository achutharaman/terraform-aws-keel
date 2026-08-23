# Tests for input validation and lifecycle preconditions.
#
# `expect_failures` inverts the assertion: the run PASSES only if the named
# object fails. Reference a `var.<name>` for a validation block, or a resource
# address for a lifecycle precondition.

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

  # See defaults.tftest.hcl: without an explicit default, the mocked `json`
  # is an invalid-JSON placeholder, which fails aws_kms_key's policy
  # validation before expect_failures gets to check the intended object.
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

variables {
  name = "unit-test-key"
}

run "rejects_alias_prefix_in_name" {
  command = plan

  variables {
    name = "alias/already-prefixed"
  }

  expect_failures = [var.name]
}

run "rejects_reserved_aws_namespace" {
  command = plan

  variables {
    name = "aws/s3"
  }

  expect_failures = [var.name]
}

run "rejects_deletion_window_below_minimum" {
  command = plan

  variables {
    deletion_window_in_days = 3
  }

  expect_failures = [var.deletion_window_in_days]
}

run "rejects_deletion_window_above_maximum" {
  command = plan

  variables {
    deletion_window_in_days = 45
  }

  expect_failures = [var.deletion_window_in_days]
}

run "rejects_invalid_key_usage" {
  command = plan

  variables {
    key_usage = "DEFINITELY_NOT_A_USAGE"
  }

  expect_failures = [var.key_usage]
}

run "rejects_non_aws_service_principal" {
  command = plan

  variables {
    service_principals = [{ name = "evil.example.com" }]
  }

  expect_failures = [var.service_principals]
}

run "rejects_duplicate_service_principals" {
  command = plan

  variables {
    service_principals = [
      { name = "cloudtrail.amazonaws.com" },
      { name = "cloudtrail.amazonaws.com" },
    ]
  }

  expect_failures = [var.service_principals]
}

run "rejects_rotation_on_asymmetric_key" {
  command = plan

  variables {
    customer_master_key_spec = "RSA_4096"
    key_usage                = "ENCRYPT_DECRYPT"
    enable_key_rotation      = true
  }

  # This is caught by a lifecycle precondition, not a variable validation,
  # so the failing object is the resource.
  expect_failures = [aws_kms_key.this]
}
