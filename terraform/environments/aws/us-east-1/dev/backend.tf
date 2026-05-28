terraform {
  # Remote state in S3 with native lock-file (Terraform 1.10+, no DynamoDB).
  # Bucket created by terraform/bootstrap/aws. Key encodes cloud/region/env so
  # additional regions and environments never collide.
  backend "s3" {
    bucket       = "e2b-challenge-terraform-state"
    key          = "aws/us-east-1/dev/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
