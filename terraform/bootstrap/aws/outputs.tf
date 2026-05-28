output "state_bucket" {
  description = "Name of the created S3 state bucket (use as the backend `bucket`)."
  value       = aws_s3_bucket.state.id
}

output "state_bucket_arn" {
  description = "ARN of the state bucket."
  value       = aws_s3_bucket.state.arn
}

output "region" {
  description = "Region the state bucket lives in (use as the backend `region`)."
  value       = var.region
}
