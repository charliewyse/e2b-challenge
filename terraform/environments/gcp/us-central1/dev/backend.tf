terraform {
  # Remote state in GCS (built-in state locking). Bucket created by
  # terraform/bootstrap/gcp. Prefix encodes cloud/region/env so additional
  # regions and environments never collide.
  backend "gcs" {
    bucket = "e2b-challenge-terraform-state"
    prefix = "gcp/us-central1/dev"
  }
}
