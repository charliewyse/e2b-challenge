provider "google" {
  project = var.project_id
}

resource "google_storage_bucket" "state" {
  name     = var.state_bucket_name
  project  = var.project_id
  location = var.location

  # Never bulk-delete the bucket holding all remote state.
  force_destroy = false

  # Uniform bucket-level access (IAM only, no ACLs) and no public exposure.
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  # Versioning enables state recovery/rollback.
  versioning {
    enabled = true
  }

  # Bound storage cost by trimming old state versions.
  lifecycle_rule {
    condition {
      num_newer_versions = var.version_retention_count
    }
    action {
      type = "Delete"
    }
  }

  # Guard against accidental destruction of the state bucket.
  lifecycle {
    prevent_destroy = true
  }
}
