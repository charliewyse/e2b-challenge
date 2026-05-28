output "state_bucket" {
  description = "Name of the created GCS state bucket (use as the backend `bucket`)."
  value       = google_storage_bucket.state.name
}

output "state_bucket_url" {
  description = "URL of the state bucket."
  value       = google_storage_bucket.state.url
}
