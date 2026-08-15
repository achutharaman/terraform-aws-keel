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
<!-- END_TF_DOCS -->
