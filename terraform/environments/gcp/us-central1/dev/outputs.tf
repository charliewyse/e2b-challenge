output "cluster_name" {
  description = "GKE cluster name."
  value       = module.gke.cluster_name
}

output "cluster_endpoint" {
  description = "GKE API endpoint."
  value       = module.gke.cluster_endpoint
}

output "workload_namespace" {
  description = "Namespace the workload is deployed into."
  value       = module.workload.namespace
}

output "workload_release" {
  description = "Helm release name of the workload."
  value       = module.workload.release_name
}

output "kubeconfig_command" {
  description = "Command to point kubectl at this cluster."
  value       = "gcloud container clusters get-credentials ${module.gke.cluster_name} --region ${var.region} --project ${var.project_id}"
}
