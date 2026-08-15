# Minimal example.
#
# The smallest useful configuration of the suite. Everything here uses module
# defaults - if a default is wrong, this example is where it shows up.
#
# COST: one customer-managed KMS key at USD 1.00/month, billed hourly
# (~USD 0.0014/hr). Applying and destroying within the hour costs fractions of
# a cent. The 7-day deletion window continues to bill after `destroy`, so
# expect roughly USD 0.23 in total. Nothing else here costs money.

module "kms" {
  source = "../../modules/kms"

  name        = "${var.name_prefix}-general"
  description = "General-purpose encryption key for the baseline example"

  tags = {
    Environment = "example"
  }
}
