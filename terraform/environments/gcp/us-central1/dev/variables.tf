variable "project_id" {
  description = "GCP project ID."
  type        = string
}

variable "region" {
  description = "GCP region."
  type        = string
  default     = "us-central1"
}

variable "cluster_name" {
  description = "GKE cluster name."
  type        = string
  default     = "e2b-dev"
}

# --- Workload ---------------------------------------------------------------

variable "namespace" {
  description = "Namespace for the workload."
  type        = string
  default     = "e2b"
}

variable "app_image_tag" {
  description = "Image tag of the workload to deploy. Pin to a digest/version in production."
  type        = string
  default     = "latest"
}

variable "service_type" {
  description = "Workload Service type."
  type        = string
  default     = "LoadBalancer"
}
