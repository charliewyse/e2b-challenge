variable "project_id" {
  description = "GCP project ID that owns the state bucket."
  type        = string
}

variable "location" {
  description = "Location for the state bucket (region like us-central1, or multi-region like US)."
  type        = string
  default     = "US"
}

variable "state_bucket_name" {
  description = "Name of the GCS bucket that stores Terraform remote state. Must be globally unique."
  type        = string
  default     = "e2b-challenge-terraform-state"
}

variable "version_retention_count" {
  description = "Number of noncurrent state versions to retain before deletion (rollback window)."
  type        = number
  default     = 10
}
