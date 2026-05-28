output "cluster_name" {
  description = "Name of the GKE cluster."
  value       = var.cluster_name
}

output "cluster_endpoint" {
  description = "Endpoint (host) for the GKE Kubernetes API server, without scheme."
  value       = google_container_cluster.primary.endpoint
}

output "cluster_ca_certificate" {
  description = "Base64-encoded cluster CA certificate (for provider configuration)."
  value       = google_container_cluster.primary.master_auth[0].cluster_ca_certificate
}

output "location" {
  description = "Region/location of the cluster."
  value       = var.region
}
