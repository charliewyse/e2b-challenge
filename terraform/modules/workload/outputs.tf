output "release_name" {
  description = "Name of the deployed Helm release."
  value       = helm_release.this.name
}

output "namespace" {
  description = "Namespace the workload is deployed into."
  value       = helm_release.this.namespace
}

output "chart_version" {
  description = "Resolved chart version of the deployed release."
  value       = helm_release.this.version
}

output "app_version" {
  description = "Application version (app image tag) deployed."
  value       = var.image.tag
}
