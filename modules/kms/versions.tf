# D-004: a child module declares required_providers but NEVER a provider block.
#
# A module containing a `provider` block cannot be used with count, for_each or
# depends_on, and Terraform cannot cleanly remove it from state. The provider
# is configured once by the root configuration and inherited here.
#
# The version constraint is a FLOOR with an upper bound at the next major
# (~> 6.0 means >= 6.0.0, < 7.0.0). Do not pin a module to an exact provider
# patch - consumers composing several modules would end up with an unsolvable
# constraint set.

terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}
