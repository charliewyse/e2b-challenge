# Verifies the bring-your-own path: when create_vpc = false, the module creates nothing and
# its outputs pass the caller-supplied IDs straight through. This is the core BYO invariant.

mock_provider "aws" {}

run "byo_vpc_passes_through_existing_ids" {
  command = plan

  variables {
    create_vpc                  = false
    name                        = "test"
    existing_vpc_id             = "vpc-0123456789abcdef0"
    existing_private_subnet_ids = ["subnet-aaa", "subnet-bbb"]
    existing_public_subnet_ids  = ["subnet-ccc"]
  }

  assert {
    condition     = output.vpc_id == "vpc-0123456789abcdef0"
    error_message = "BYO vpc_id must equal existing_vpc_id"
  }

  assert {
    condition     = join(",", output.private_subnet_ids) == "subnet-aaa,subnet-bbb"
    error_message = "BYO private subnets must pass through unchanged"
  }

  assert {
    condition     = join(",", output.public_subnet_ids) == "subnet-ccc"
    error_message = "BYO public subnets must pass through unchanged"
  }
}
