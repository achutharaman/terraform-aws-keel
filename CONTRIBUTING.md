# Contributing

## Setup

```bash
# Terraform 1.15.x — match CI
tfenv install 1.15.8 && tfenv use 1.15.8   # or asdf / mise

pip install pre-commit checkov
brew install tflint trivy terraform-docs    # or your platform equivalent

pre-commit install
```

`pre-commit run --all-files` runs exactly what CI runs. If it passes locally,
CI passes.

## Module conventions

Every module in `modules/` must have:

```
main.tf  variables.tf  outputs.tf  versions.tf  README.md  tests/
```

And must obey:

- **No `provider` blocks.** `required_providers` in `versions.tf` only.
- **No calls to other modules in this repo.** Take values, not modules. If
  your module needs a KMS key, take `kms_key_arn` as a nullable string.
- **Every variable typed and described.** tflint enforces this; the
  descriptions become the registry documentation.
- **Every created resource exposed as an output**, ID and ARN, whether or not
  anything consumes it yet.
- **A `tags` input**, merged into every taggable resource.
- **A cost note in the README** for anything with recurring charges.

## Provider version constraints

Use `~> 6.0` — a floor with an upper bound at the next major. Never pin a
module to an exact provider patch: consumers composing several modules end up
with an unsolvable constraint set.

## Tests

Native tests live in `modules/<name>/tests/` and run from inside the module
directory:

```bash
cd modules/kms
terraform init -backend=false
terraform test
```

Use `mock_provider` so tests need no AWS credentials and cost nothing. A test
that requires real AWS access belongs in `test/` as Terratest, behind the
manual integration workflow — not in the pull request path.

Cover, at minimum:

- Defaults are what the README claims they are.
- Every `validation` block rejects at least one bad input (`expect_failures`).
- Every `lifecycle` precondition is triggered by at least one case.

## Security scanners

Trivy and Checkov both run. Their rule sets overlap but do not match, which is
why both are here.

**Every suppression requires a justification comment.** An entry in
`.trivyignore` or `skip-check` in `.checkov.yml` without a stated reason will
be rejected in review. Suppress the narrowest thing that works — a specific
check on a specific resource, not a whole rule globally.

## Documentation

`terraform-docs` output is injected between the `BEGIN_TF_DOCS` /
`END_TF_DOCS` markers in each README. CI fails on drift. Do not hand-edit
inside the markers; run `pre-commit run terraform_docs --all-files`.

## Commits and releases

Conventional Commits:

```
feat(kms): support asymmetric key specs
fix(networking): correct route table association for the third AZ
docs(readme): document NAT cost tradeoffs
```

Releases are cut by tagging `main`:

```bash
git tag -a v0.2.0 -m "s3-bucket module"
git push origin v0.2.0
```

The Terraform Registry picks up semver tags automatically. Pre-1.0, breaking
changes bump the minor version.

## Changing something already released

Before opening the pull request, state in the description:

- Which modules, examples, tests and docs are affected.
- Whether it breaks an existing interface (a renamed or removed variable or
  output is breaking).
- Whether it forces resource replacement or otherwise breaks existing state,
  and what the migration is (`moved` block, `terraform state mv`, or a
  documented manual step).

Renaming a variable is a breaking change even if it "just" renames. Prefer
adding the new one, deprecating the old in its description, and removing it at
the next major.

## Updating the decision log

Any design decision that a future reader might reasonably question goes in
`docs/DECISIONS.md` with a `D-nnn` identifier and a rationale — including
decisions to *not* do something.
