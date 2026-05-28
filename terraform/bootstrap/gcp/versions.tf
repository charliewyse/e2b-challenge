terraform {
  required_version = "~> 1.10"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }

  # Local state on purpose: this config creates the remote-state bucket itself, so it
  # cannot store its state remotely (chicken-and-egg). Run once; it is low-churn.
  # Keep terraform.tfstate here safe, or migrate it into the bucket afterwards.
}
