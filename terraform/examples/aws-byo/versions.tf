terraform {
  required_version = "~> 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.12"
    }
  }

  # Separate state from the cluster: the customer owns the cluster's state;
  # we own only the workload's. Bucket created by terraform/bootstrap/aws.
  backend "s3" {
    bucket       = "e2b-challenge-terraform-state"
    key          = "aws/byo/workload/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
