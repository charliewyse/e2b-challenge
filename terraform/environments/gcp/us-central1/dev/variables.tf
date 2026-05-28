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
  description = "GKE cluster name (created, or looked up when create_cluster is false)."
  type        = string
  default     = "e2b-dev"
}

# --- Bring-your-own toggles -------------------------------------------------

variable "create_network" {
  description = "Create a VPC + subnet, or bring your own via existing_* inputs."
  type        = bool
  default     = true
}

variable "create_cluster" {
  description = "Create a GKE cluster, or connect to an existing one by name."
  type        = bool
  default     = true
}

variable "existing_network" {
  description = "Existing VPC self_link/name (when create_network = false)."
  type        = string
  default     = null
}

variable "existing_subnetwork" {
  description = "Existing subnetwork self_link/name (when create_network = false)."
  type        = string
  default     = null
}

variable "existing_pods_range_name" {
  description = "Existing pods secondary range name (when create_network = false)."
  type        = string
  default     = null
}

variable "existing_services_range_name" {
  description = "Existing services secondary range name (when create_network = false)."
  type        = string
  default     = null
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
