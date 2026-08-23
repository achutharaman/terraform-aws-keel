# terraform-aws-baseline — Living Spec & Decision Log

> Destination: `docs/DECISIONS.md` in the repo.
> Also serves as thread-portable context: paste or upload this into a fresh
> conversation to resume without re-explaining the project.

**Last updated:** 2026-08-15 · **Status:** scaffold complete, `kms` module built

---

## 1. Project identity

| Field | Value |
|---|---|
| Repo name | `terraform-aws-baseline` |
| Registry address | `<gh-username>/baseline/aws` |
| License | MIT |
| Sibling project | `sar-aws-barnacle` (Python CLI, *detects* cost waste / hygiene issues) |
| Relationship | Barnacle detects; baseline prevents. Cross-linked in both READMEs. |

**Naming decision (D-001):** the working name `sar-aws-baseline` was rejected.
The Terraform Registry requires repositories to be named
`terraform-<PROVIDER>-<NAME>` with a lowercase provider segment; a repo not
matching this pattern does not appear in the registry upload picker at all.
Registry addresses are namespaced by GitHub username, so there is no global
collision risk with other `terraform-aws-baseline` repos. "SAR" suite branding
lives in the namespace and README, not the repo name. Barnacle keeps its name
(it is a CLI, not a registry artifact).

---

## 2. Locked versions & tooling

| Item | Decision | Notes |
|---|---|---|
| Terraform (module floor) | `>= 1.10` | Permissive floor; consumers dislike tight core constraints |
| Terraform (CI + local) | `1.15.x` | 1.15.8 is current stable (Jul 2026); 1.16 still beta |
| AWS provider | `~> 6.0` | 6.60.0 current (Aug 2026). v6 added per-resource `region` |
| Security scanning | **Trivy + Checkov** | Both, with a documented skip-list |
| ~~tfsec~~ | **Rejected** | Deprecated, merged into Trivy, may misparse HCL from TF 1.8+ |
| ~~Terrascan~~ | **Rejected** | Archived Nov 2025 |
| Linting | tflint | |
| Formatting | `terraform fmt` | |
| Docs | terraform-docs, CI-enforced | |
| Pre-commit | fmt, validate, tflint, trivy, checkov, terraform-docs | |

**Testing decision (D-002):** native `terraform test` (`.tftest.hcl`) is
primary — HCL reinforces the language being learned, `command = plan` costs
$0, no Go toolchain in the main CI path. **One** Terratest suite (networking,
apply-and-verify, NAT disabled) behind manual workflow dispatch, to
demonstrate both capabilities without per-PR spend.

---

## 3. v1 scope

Six modules. Cut from the original brief:

| Cut | Reason | Revisit |
|---|---|---|
| IAM Identity Center assignments | Requires an Org with Identity Center pre-enabled; untestable in a sandbox; would make the full example unrunnable | v1.1, opt-in submodule |
| SCPs | Management-account only; a misfired SCP can lock the operator out of their own account — unacceptable in an example a stranger runs | v1.1 |
| Combined "encryption" module | KMS and S3 baseline are unrelated concerns; S3 is a shared building block the audit module consumes | Split, see below |

### Modules

| # | Module | Scope | Cost posture |
|---|---|---|---|
| 1 | `kms` | CMKs, rotation, key policies | CMK $1/mo prorated; default off in examples |
| 2 | `s3-bucket` | Block public access, encryption, versioning, access logging | Free at baseline volume |
| 3 | `networking` | VPC, public/private subnets across AZs, cost-configurable NAT, flow logs | Free with NAT off |
| 4 | `audit` | CloudTrail (multi-region, log file validation), AWS Config baseline rules, GuardDuty | Trail free; Config & GuardDuty opt-in |
| 5 | `identity` | IAM roles/policies (least privilege), password & MFA policy | Free |
| 6 | `cost` | AWS Budgets + alerts, tagging enforcement via Config rules | First 2 budgets free |

### Build order

`kms` → `s3-bucket` → `networking` → `audit` → `identity` → `cost` → root composition

Rationale: `kms` is the smallest surface for establishing repo conventions and
CI. `audit` lands fourth because it consumes the outputs of two earlier
modules and is the natural composition showcase. The root composition is last
because module-level `count` / `one()` / splat handling is clearer after the
modules exist.

---

## 4. Design rules (non-negotiable)

**D-003 — Modules depend on values, never on other modules.**
No module calls another module internally. `audit` takes
`log_bucket_name` (string) and `kms_key_arn` (nullable string); it does not
know or care whether those came from this suite. The *caller* wires them.
This is what makes modules independently usable, independently removable, and
testable with literal strings — which is what keeps `terraform test` at $0.

**D-004 — No `provider` blocks in child modules.** Only `required_providers`
in `versions.tf`. A module containing a provider block cannot be used with
`count`, `for_each`, or `depends_on`, and cannot be cleanly removed from
state.

**D-005 — No `terraform_remote_state`, no data-source lookup-by-name for
cross-module wiring.** Explicit inputs and outputs only. Both alternatives
create coupling that `terraform plan` cannot show you.

**D-006 — Every module accepts `tags` and merges it into every taggable
resource.**

**D-007 — Every module outputs the ID and ARN of everything it creates**,
whether or not a current consumer needs it.

**D-008 — Anything costing more than ~$1/month is opt-in behind an explicit
flag, never a default.** Resolves the tension between "secure defaults" and
"cheap defaults".

**D-010 — Reusable modules do not commit `.terraform.lock.hcl`.**
A lock file records provider hashes for a *deployable configuration*.
Committing one in a published module would pin every consumer to our resolved
versions and defeat the `~> 6.0` constraint. Deployable root configurations
should commit theirs; this repo publishes modules, so it is gitignored.

**D-011 — Unit tests use `mock_provider`; nothing in the pull-request path
touches AWS.**
`terraform test` normally reads real data sources during `command = plan`,
which would require credentials even though it creates nothing. Mocking the
provider removes that requirement entirely, so a fork can open a PR and get a
full green build with no AWS access. The cost: mocked data sources return fake
values, so rendered `aws_iam_policy_document` JSON cannot be asserted on.
Policy *content* verification is deferred to the integration workflow; policy
*structure* is covered by validation tests.

**D-012 — Modules do not carry a `create` / `enabled` flag.**
The widespread `create = true` pattern forces `count` onto every resource and
`try()`/`one()` onto every output. Callers use `count` on the module block
instead, and unwrap with `one(module.x[*].output)` — which yields `null`, which
flows directly into downstream modules' nullable inputs. Cleaner, and it makes
the optionality visible at the call site rather than buried in the module.

---

## 5. Cost model

Operator constraint: **free tier / near zero**. All figures to be verified
against AWS pricing before any `apply`.

| Resource | Cost | Module default |
|---|---|---|
| VPC, subnets, IGW, route tables, SGs | Free | On |
| NAT Gateway | ~$32/mo each + data processing | **Off** |
| CloudTrail — 1 multi-region management-events trail | Free (first per account) | On |
| CloudTrail data events | Paid | **Off**, requires explicit opt-in |
| S3 log storage, baseline volume | Cents | On |
| KMS CMK | $1/mo prorated hourly | **Off** (AWS-managed keys default) |
| AWS Config recorder + rules | ~$2–5/mo on a quiet account | **Off** |
| GuardDuty | 30-day trial, then usage-based | **Off** |
| AWS Budgets | First 2 free | On |
| VPC flow logs → CloudWatch | ~$0.50/GB ingest | On, short retention |

**Gotchas recorded:**
- A KMS key scheduled for deletion is **still billed** for the full pending
  window (7-day minimum). Default `deletion_window_in_days = 7`.
- AWS Config recorder must be scoped to an explicit resource-type allowlist,
  not "all supported resources".

### Example tiers
- `examples/minimal` — $0/mo, safe to apply and leave running.
- `examples/complete` — costed and labelled with a teardown warning. CI
  plan-validates it; the operator may never apply it.

---

## 6. Repo layout

```
terraform-aws-baseline/
├── main.tf variables.tf outputs.tf versions.tf   # root composition (built last)
├── README.md LICENSE CONTRIBUTING.md .gitignore
├── docs/DECISIONS.md
├── modules/<name>/{main,variables,outputs,versions}.tf + README.md + tests/
├── examples/{minimal,complete}/
├── test/                                          # Go module, Terratest, manual dispatch
├── .github/workflows/{ci,release,integration}.yml
└── .pre-commit-config.yaml .tflint.hcl .trivyignore .checkov.yml
```

**Monorepo decision (D-009):** one repo, one registry listing, submodules
consumed as `<gh-user>/baseline/aws//modules/networking`. Rejected the
five-separate-repos alternative: five CI pipelines and five thin repos
fragment the portfolio story, and cross-module examples become a versioning
problem. Composability is enforced by D-003 (interface design), not by repo
boundaries, so nothing is lost.

Native tests live in `modules/<name>/tests/` because `terraform test` runs
from within the module directory. CI iterates over `modules/*`.

---

## 7. Open questions

| # | Question | Status |
|---|---|---|
| Q-1 | AWS account topology — standalone / management / member? | **Open.** Run `aws organizations describe-organization`. Only affects `is_organization_trail` (default `false`) in v1. |
| Q-2 | GitHub username for the registry namespace | **Open.** Scaffolded as the literal `<Achutharaman>`; find-and-replace across the repo. |
| Q-3 | Default AWS region for examples | **Provisional.** Scaffolded as `us-east-1` in both examples' `region` variable default. |
| Q-4 | Copyright holder name in LICENSE | **Open.** Scaffolded as `<YOUR NAME>`. |

---

## 8. Changelog

| Date | Change |
|---|---|
| 2026-08-15 | Initial spec. D-001 through D-009 agreed. Scope cut to six modules. Versions and tooling locked. |
| 2026-08-15 | Repo scaffolded. D-010, D-011, D-012 added during build. `kms` module complete with 12 unit tests, both examples, CI/release/integration workflows, pre-commit, tflint/Trivy/Checkov/terraform-docs config. |
