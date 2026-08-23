# terraform-aws-baseline

Composable Terraform modules that stand up a secure, well-governed AWS account
baseline — networking, identity, audit, cost guardrails and encryption — with
defaults that are secure *and* cheap.

> **Part of the SAR AWS toolkit.**
> [`sar-aws-barnacle`](https://github.com/<Achutharaman>/sar-aws-barnacle) is a
> Python CLI that **detects** cost waste and hygiene issues in an existing AWS
> account. This repo is the flip side: it **prevents** them, by provisioning
> the account correctly from the start. Barnacle tells you what went wrong;
> baseline stops it going wrong.

## Status

Early development. Modules land one at a time; the repo is kept valid and
green at every commit.

| Module | Status | Purpose |
|---|---|---|
| [`kms`](modules/kms) | ✅ available | Customer-managed keys, rotation, key policies |
| `s3-bucket` | 🚧 next | Block public access, encryption, versioning, access logging |
| `networking` | 📋 planned | VPC, subnets across AZs, cost-configurable NAT, flow logs |
| `audit` | 📋 planned | CloudTrail, AWS Config baseline rules, GuardDuty |
| `identity` | 📋 planned | Least-privilege IAM roles, password and MFA policy |
| `cost` | 📋 planned | AWS Budgets with alerts, tagging enforcement |

The repo root will become an optional composition layer wiring all six modules
behind `enable_*` flags, once they exist.

## Design principles

These are enforced, not aspirational. Full rationale in
[`docs/DECISIONS.md`](docs/DECISIONS.md).

1. **Modules depend on values, never on other modules.** No module calls
   another. The `audit` module takes `kms_key_arn` as a nullable string — it
   neither knows nor cares whether that came from this suite, from a key
   created years ago, or from a literal in a test. Composition happens in the
   caller. This is what makes every module independently usable, independently
   removable, and testable without provisioning its dependencies.
2. **No `provider` blocks in child modules.** Only `required_providers`. A
   module with a provider block cannot be used with `count`, `for_each` or
   `depends_on`, and cannot be cleanly removed from state.
3. **No `terraform_remote_state`, no data-source lookup-by-name for
   cross-module wiring.** Explicit inputs and outputs only. Both alternatives
   create coupling that `terraform plan` cannot show you.
4. **Anything costing more than ~$1/month is opt-in.** Secure defaults and
   cheap defaults do not have to conflict; they just need a flag.

## Requirements

| | Version |
|---|---|
| Terraform | `>= 1.10` (developed and CI-tested against 1.15.8) |
| AWS provider | `~> 6.0` |

## Quickstart

```bash
git clone https://github.com/<Achutharaman>/terraform-aws-baseline
cd terraform-aws-baseline

# Local hooks — mirror CI exactly
pre-commit install
pre-commit run --all-files

# Unit tests: mocked providers, no AWS credentials, no cost
cd modules/kms && terraform init -backend=false && terraform test
```

## Consuming a module

```hcl
module "kms" {
  source  = "<Achutharaman>/baseline/aws//modules/kms"
  version = "~> 0.1"

  name = "audit-logs"
}
```

## Cost

Every example documents its own estimated monthly cost. Summary:

| Example | Monthly | Create-and-destroy cycle |
|---|---|---|
| [`minimal`](examples/minimal) | ~$1.00 | ~$0.23 |
| [`complete`](examples/complete) | ~$2.00 | ~$1.25 |

Module-level cost posture:

| Resource | Cost | Default |
|---|---|---|
| VPC, subnets, IGW, route tables, security groups | Free | On |
| NAT Gateway | ~$32/mo each + data processing | **Off** |
| CloudTrail — one multi-region management-events trail | Free (first per account) | On |
| CloudTrail data events | Paid | **Off** |
| KMS customer-managed key | $1/mo, prorated hourly | **Off** |
| AWS Config recorder + rules | ~$2–5/mo on a quiet account | **Off** |
| GuardDuty | 30-day trial, then usage-based | **Off** |
| AWS Budgets | First two free | On |

Figures are indicative. Verify against current AWS pricing for your region
before applying anything.

## Testing

Two layers, deliberately split:

- **Native `terraform test`** (`modules/*/tests/*.tftest.hcl`) — the primary
  layer. Uses `mock_provider`, so it runs with no AWS credentials and costs
  nothing. A fork can open a pull request and get a full green build without
  any access to an AWS account.
- **Terratest** (`test/`) — one suite, targeting `networking`, behind a manual
  `workflow_dispatch`. Never runs on a pull request.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT. See [LICENSE](LICENSE).
