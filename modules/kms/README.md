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
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.10 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | ~> 6.0 |

## Resources

| Name | Type |
|------|------|
| [aws_kms_alias.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_alias) | resource |
| [aws_kms_key.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_key) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_iam_policy_document.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_name"></a> [name](#input\_name) | Short name for the key. Used for the primary alias (alias/<name>) and the Name tag. Do not include the "alias/" prefix. | `string` | n/a | yes |
| <a name="input_additional_aliases"></a> [additional\_aliases](#input\_additional\_aliases) | Extra aliases for the key, beyond the automatic alias/<name>. The "alias/" prefix is added if omitted. | `list(string)` | `[]` | no |
| <a name="input_customer_master_key_spec"></a> [customer\_master\_key\_spec](#input\_customer\_master\_key\_spec) | Key material specification. SYMMETRIC\_DEFAULT is correct for almost all encryption-at-rest use cases. | `string` | `"SYMMETRIC_DEFAULT"` | no |
| <a name="input_deletion_window_in_days"></a> [deletion\_window\_in\_days](#input\_deletion\_window\_in\_days) | Waiting period before a scheduled key deletion completes, in days. NOTE: the key is still billed for the entire window, so a longer window costs more after teardown. Minimum 7, maximum 30. | `number` | `7` | no |
| <a name="input_description"></a> [description](#input\_description) | Description applied to the key. Defaults to "KMS key: <name>". | `string` | `null` | no |
| <a name="input_enable_key_rotation"></a> [enable\_key\_rotation](#input\_enable\_key\_rotation) | Enable automatic annual rotation of the key material. Only valid for symmetric encryption keys. | `bool` | `true` | no |
| <a name="input_key_administrators"></a> [key\_administrators](#input\_key\_administrators) | IAM principal ARNs granted key administration (but not use). Typically roles, not users. | `list(string)` | `[]` | no |
| <a name="input_key_usage"></a> [key\_usage](#input\_key\_usage) | Intended use of the key: ENCRYPT\_DECRYPT, SIGN\_VERIFY, or GENERATE\_VERIFY\_MAC. | `string` | `"ENCRYPT_DECRYPT"` | no |
| <a name="input_key_users"></a> [key\_users](#input\_key\_users) | IAM principal ARNs granted cryptographic use of the key (Encrypt, Decrypt, GenerateDataKey). | `list(string)` | `[]` | no |
| <a name="input_multi_region"></a> [multi\_region](#input\_multi\_region) | Create a multi-Region primary key. Cannot be changed after creation - flipping this forces replacement of the key and permanently loses access to anything encrypted under it. | `bool` | `false` | no |
| <a name="input_policy"></a> [policy](#input\_policy) | Complete key policy JSON, replacing the generated policy entirely. DANGEROUS: a policy without a valid administrator principal permanently orphans the key - not even AWS Support can recover it. Leave null unless you know exactly why you need this. | `string` | `null` | no |
| <a name="input_rotation_period_in_days"></a> [rotation\_period\_in\_days](#input\_rotation\_period\_in\_days) | Number of days between automatic rotations. Ignored when enable\_key\_rotation is false. | `number` | `365` | no |
| <a name="input_service_principals"></a> [service\_principals](#input\_service\_principals) | AWS service principals granted use of the key, each optionally scoped by<br/>conditions. This is how other modules in this suite - CloudTrail, Config,<br/>S3 - get access without this module depending on them.<br/><br/>Example:<br/><br/>  service\_principals = [{<br/>    name = "cloudtrail.amazonaws.com"<br/>    conditions = [{<br/>      test     = "StringEquals"<br/>      variable = "aws:SourceAccount"<br/>      values   = ["123456789012"]<br/>    }]<br/>  }] | <pre>list(object({<br/>    name = string<br/>    # optional() supplies a default when the caller omits the attribute, so a<br/>    # caller can pass just { name = "..." } and get sane actions.<br/>    actions = optional(list(string), [<br/>      "kms:Decrypt",<br/>      "kms:DescribeKey",<br/>      "kms:Encrypt",<br/>      "kms:GenerateDataKey*",<br/>      "kms:ReEncrypt*",<br/>    ])<br/>    conditions = optional(list(object({<br/>      test     = string<br/>      variable = string<br/>      values   = list(string)<br/>    })), [])<br/>  }))</pre> | `[]` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to the key. A Name tag is added automatically from var.name. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_alias_arns"></a> [alias\_arns](#output\_alias\_arns) | Map of alias name to alias ARN. |
| <a name="output_alias_names"></a> [alias\_names](#output\_alias\_names) | All alias names attached to the key, including the primary alias. |
| <a name="output_key_arn"></a> [key\_arn](#output\_key\_arn) | The ARN of the KMS key. This is the value other modules consume as kms\_key\_arn. |
| <a name="output_key_id"></a> [key\_id](#output\_key\_id) | The globally unique identifier for the KMS key. |
| <a name="output_policy_json"></a> [policy\_json](#output\_policy\_json) | The effective key policy document, rendered. Useful for debugging and for asserting on in tests. |
| <a name="output_primary_alias_arn"></a> [primary\_alias\_arn](#output\_primary\_alias\_arn) | The ARN of the primary alias. |
| <a name="output_primary_alias_name"></a> [primary\_alias\_name](#output\_primary\_alias\_name) | The primary alias for the key, in the form alias/<name>. |
| <a name="output_rotation_enabled"></a> [rotation\_enabled](#output\_rotation\_enabled) | Whether automatic key rotation is enabled. |
<!-- END_TF_DOCS -->
