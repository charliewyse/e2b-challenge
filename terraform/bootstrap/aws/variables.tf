variable "region" {
  description = "AWS region for the state bucket."
  type        = string
  default     = "us-east-1"
}

variable "state_bucket_name" {
  description = "Name of the S3 bucket that stores Terraform remote state. Must be globally unique."
  type        = string
  default     = "e2b-challenge-terraform-state"
}

variable "noncurrent_version_expiration_days" {
  description = "Days to retain noncurrent state versions before expiry (state history / rollback window)."
  type        = number
  default     = 90
}

variable "tags" {
  description = "Tags applied to the state bucket."
  type        = map(string)
  default = {
    Project   = "e2b-challenge"
    ManagedBy = "terraform"
    Purpose   = "terraform-remote-state"
  }
}
