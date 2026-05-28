terraform {
  required_version = "~> 1.10"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.12"
    }
  }

  # Separate state from the cluster. Bucket created by terraform/bootstrap/gcp.
  backend "gcs" {
    bucket = "e2b-challenge-terraform-state"
    prefix = "gcp/byo/workload"
  }
}
