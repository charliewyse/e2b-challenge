output "cluster_name" {
  description = "EKS cluster name."
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "EKS API endpoint."
  value       = module.eks.cluster_endpoint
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
  value       = "aws eks update-kubeconfig --name ${module.eks.cluster_name} --region ${var.region}"
}
