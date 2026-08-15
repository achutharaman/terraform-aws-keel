terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# The provider is configured HERE, in the root configuration - never inside a
# module. See D-004.
provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = "terraform-aws-baseline"
      Example   = "minimal"
      ManagedBy = "terraform"
    }
  }
}
