# Root module.
#
# This is currently a placeholder. It becomes the composition layer - wiring
# every submodule together behind enable_* flags - once all six submodules
# exist. See docs/DECISIONS.md, build order.
#
# It is a valid (empty) Terraform module today, so `terraform validate` passes
# and the repo stays green at every commit.

terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}
