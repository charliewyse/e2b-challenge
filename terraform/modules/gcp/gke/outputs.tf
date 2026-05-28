output "cluster_name" {
  description = "Name of the GKE cluster."
  value       = var.cluster_name
}

output "cluster_endpoint" {
  description = "Endpoint (host) for the GKE Kubernetes API server, without scheme."
  value       = local.cluster_endpoint
}

output "cluster_ca_certificate" {
  description = "Base64-encoded cluster CA certificate (for provider configuration)."
  value       = local.cluster_ca
}

output "location" {
  description = "Region/location of the cluster."
  value       = var.region
}
