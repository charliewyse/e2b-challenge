output "cluster_name" {
  description = "Name of the EKS cluster."
  value       = var.cluster_name
}

output "cluster_endpoint" {
  description = "Endpoint for the EKS Kubernetes API server."
  value       = local.cluster_endpoint
}

output "cluster_ca_certificate" {
  description = "Base64-encoded cluster CA certificate (for provider configuration)."
  value       = local.cluster_ca
}

output "cluster_oidc_issuer_url" {
  description = "OIDC issuer URL for IRSA. Empty when using a bring-your-own cluster."
  value       = var.create_cluster ? module.eks[0].cluster_oidc_issuer_url : null
}
