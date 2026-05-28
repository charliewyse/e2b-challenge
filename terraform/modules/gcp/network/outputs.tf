output "network" {
  description = "VPC network self_link/name for the cluster."
  value       = google_compute_network.vpc.id
}

output "subnetwork" {
  description = "Subnetwork self_link/name for the cluster."
  value       = google_compute_subnetwork.cluster.id
}

output "pods_range_name" {
  description = "Secondary range name for pods."
  value       = google_compute_subnetwork.cluster.secondary_ip_range[0].range_name
}

output "services_range_name" {
  description = "Secondary range name for services."
  value       = google_compute_subnetwork.cluster.secondary_ip_range[1].range_name
}
