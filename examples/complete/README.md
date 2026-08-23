# Complete example

Exercises every meaningful input across the suite. CI plan-validates this
example on every pull request.

This example grows as modules land. Today it provisions two KMS keys and
demonstrates cross-module wiring by value (D-003): CloudTrail and Config are
granted use of a key via `service_principals`, without the `kms` module having
any dependency on an audit module.

## Estimated cost

| Resource | Monthly | Notes |
|---|---|---|
| KMS customer-managed key x2 | ~$2.00 | Billed hourly, ~$0.0028/hr combined |

**Teardown warning.** The audit key uses a 7-day deletion window and the data
key uses 30 days. Both continue to be billed for the full window after
`terraform destroy`. A full create-and-destroy cycle costs roughly **$1.25**.
If you want a cheaper teardown, set both windows to 7.

## Usage

```bash
terraform init
terraform plan
terraform apply
terraform destroy
```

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

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_kms_audit"></a> [kms\_audit](#module\_kms\_audit) | ../../modules/kms | n/a |
| <a name="module_kms_data"></a> [kms\_data](#module\_kms\_data) | ../../modules/kms | n/a |

## Resources

| Name | Type |
|------|------|
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_key_administrator_arns"></a> [key\_administrator\_arns](#input\_key\_administrator\_arns) | IAM principal ARNs to grant KMS key administration. Leave empty to rely on the account root statement only. | `list(string)` | `[]` | no |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Prefix for resource names, to avoid collisions if the example is applied more than once. | `string` | `"baseline-full"` | no |
| <a name="input_region"></a> [region](#input\_region) | AWS region to deploy the example into. | `string` | `"us-east-1"` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_audit_kms_alias_names"></a> [audit\_kms\_alias\_names](#output\_audit\_kms\_alias\_names) | All aliases attached to the audit key. |
| <a name="output_audit_kms_key_arn"></a> [audit\_kms\_key\_arn](#output\_audit\_kms\_key\_arn) | ARN of the audit encryption key. |
| <a name="output_audit_kms_policy_json"></a> [audit\_kms\_policy\_json](#output\_audit\_kms\_policy\_json) | Rendered key policy for the audit key. Useful for verifying service principal grants. |
| <a name="output_data_kms_key_arn"></a> [data\_kms\_key\_arn](#output\_data\_kms\_key\_arn) | ARN of the general-purpose data key. |
<!-- END_TF_DOCS -->
