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
<!-- END_TF_DOCS -->
