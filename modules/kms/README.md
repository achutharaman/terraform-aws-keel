# `kms`

Creates a single AWS KMS customer-managed key with rotation on by default, a
derived alias, and a generated key policy that supports IAM principals and AWS
service principals.

Part of [`terraform-aws-baseline`](../../README.md).

## Design notes

**One key per module call.** This module deliberately does not take a map of
keys and `for_each` internally. If you need five keys, call the module five
times, or use `for_each` on the module block. The reason: a resource-level
`for_each` inside the module would force every output to become a map, which
makes the common single-key case awkward for every consumer in order to serve
the rare case.

**No `create` / `enabled` flag.** Many registry modules include a
`create = true` variable so callers can conditionally provision nothing. This
module does not. A module whose job is "create a key" should not be able to
create no key — use `count` on the module block instead:

```hcl
module "kms" {
  count  = var.enable_encryption ? 1 : 0
  source = "..."
  name   = "my-key"
}

# Consumers then use one() to unwrap:
kms_key_arn = one(module.kms[*].key_arn)  # null when count = 0
```

That `null` flows straight into any downstream module's nullable
`kms_key_arn` input, which is exactly the composition pattern this suite uses.

## Where this burns you in production

- **A bad key policy is unrecoverable.** KMS does not treat account
  administrators as implicitly privileged on a customer-managed key; the key
  policy is authoritative. Remove the account-root statement and the key is
  permanently orphaned — AWS Support cannot recover it. That is why `var.policy`
  is a documented-dangerous escape hatch rather than the primary interface.
- **`multi_region` is immutable.** Changing it forces replacement. Terraform
  will happily plan a destroy-and-create, and everything encrypted under the
  old key becomes unreadable. Decide once.
- **Scheduled deletion still bills.** A key in `PendingDeletion` is charged the
  full $1/month rate for the entire window. The default here is the 7-day
  minimum for that reason.
- **Service principal grants without conditions are broad.** Any account can
  ask CloudTrail to write to your key if you grant
  `cloudtrail.amazonaws.com` unconditionally. Always scope with
  `aws:SourceAccount` or `aws:SourceArn` — the `complete` example shows the
  pattern.
- **Alias `for_each` uses a set, not a list.** If it used a list, removing the
  first alias would shift every index and Terraform would destroy and recreate
  all remaining aliases. Sets key by value, so removals are surgical.

## Usage

```hcl
module "kms" {
  source = "<Achutharaman>/baseline/aws//modules/kms"

  name        = "audit-logs"
  description = "Encryption key for CloudTrail and Config"

  key_administrators = ["arn:aws:iam::123456789012:role/PlatformAdmin"]

  service_principals = [{
    name = "cloudtrail.amazonaws.com"
    conditions = [{
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = ["123456789012"]
    }]
  }]

  tags = { Environment = "prod" }
}
```

## Cost

One customer-managed key: **$1.00/month**, billed hourly at ~$0.0014/hr.
Rotation itself is free; keys retained through many rotations may incur
additional charges after several years. API requests are billed per 10,000
after the free tier, which a baseline account will not approach.

## Tests

```bash
cd modules/kms
terraform init -backend=false
terraform test
```

Tests use `mock_provider`, so they make no AWS API calls and need no
credentials. They assert configuration, not rendered policy JSON — mocked data
sources return fake values, so the `aws_iam_policy_document` output is not
meaningful under mocks. Policy content is verified in the integration
workflow.

<!-- BEGIN_TF_DOCS -->
<!-- END_TF_DOCS -->
