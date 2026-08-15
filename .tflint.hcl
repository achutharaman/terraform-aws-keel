# tflint configuration.
#
# The `terraform` plugin lints HCL style and language use.
# The `aws` plugin knows about AWS resource schemas - it catches invalid
# instance types, malformed ARNs, deprecated arguments, etc.
#
# Plugin versions are pinned and updated by Dependabot.

plugin "terraform" {
  enabled = true
  preset  = "recommended"
}

plugin "aws" {
  enabled = true
  version = "0.38.0"
  source  = "github.com/terraform-linters/tflint-ruleset-aws"
}

config {
  call_module_type = "local"
}

# Every variable must have a type and a description. Non-negotiable for a
# published module - these become the registry documentation.
rule "terraform_documented_variables" {
  enabled = true
}

rule "terraform_documented_outputs" {
  enabled = true
}

rule "terraform_typed_variables" {
  enabled = true
}

rule "terraform_naming_convention" {
  enabled = true
  format  = "snake_case"
}

rule "terraform_unused_declarations" {
  enabled = true
}

rule "terraform_deprecated_interpolation" {
  enabled = true
}

rule "terraform_required_version" {
  enabled = true
}

rule "terraform_required_providers" {
  enabled = true
}
