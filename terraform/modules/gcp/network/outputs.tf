# Identical outputs whether created or supplied, so the GKE module is agnostic.

output "network" {
  description = "VPC network self_link/name for the cluster."
  value       = var.create_network ? google_compute_network.vpc[0].id : var.existing_network
}

output "subnetwork" {
  description = "Subnetwork self_link/name for the cluster."
  value       = var.create_network ? google_compute_subnetwork.cluster[0].id : var.existing_subnetwork
}

output "pods_range_name" {
  description = "Secondary range name for pods."
  value       = var.create_network ? google_compute_subnetwork.cluster[0].secondary_ip_range[0].range_name : var.existing_pods_range_name
}

output "services_range_name" {
  description = "Secondary range name for services."
  value       = var.create_network ? google_compute_subnetwork.cluster[0].secondary_ip_range[1].range_name : var.existing_services_range_name
}
