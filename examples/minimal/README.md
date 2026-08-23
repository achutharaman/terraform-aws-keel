# Minimal example

The smallest useful configuration of `terraform-aws-baseline`. Every value is
a module default, so this example doubles as a check that the defaults are
sensible on their own.

This example grows as modules land. Today it provisions a single KMS key.

## Estimated cost

| Resource | Monthly | Notes |
|---|---|---|
| KMS customer-managed key | ~$1.00 | Billed hourly. ~$0.0014/hr. |

Applying and destroying inside an hour costs well under a cent. Be aware that
a key scheduled for deletion **continues to be billed for the full 7-day
window**, so a create-and-destroy cycle costs roughly **$0.23** in total.

## Usage

```bash
terraform init
terraform plan
terraform apply
# ... inspect ...
terraform destroy
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.10 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6.0 |

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_kms"></a> [kms](#module\_kms) | ../../modules/kms | n/a |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Prefix for resource names, to avoid collisions if the example is applied more than once. | `string` | `"baseline-min"` | no |
| <a name="input_region"></a> [region](#input\_region) | AWS region to deploy the example into. | `string` | `"us-east-1"` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_kms_alias_name"></a> [kms\_alias\_name](#output\_kms\_alias\_name) | Primary alias of the general-purpose KMS key. |
| <a name="output_kms_key_arn"></a> [kms\_key\_arn](#output\_kms\_key\_arn) | ARN of the general-purpose KMS key. |
| <a name="output_kms_key_id"></a> [kms\_key\_id](#output\_kms\_key\_id) | ID of the general-purpose KMS key. |
<!-- END_TF_DOCS -->
