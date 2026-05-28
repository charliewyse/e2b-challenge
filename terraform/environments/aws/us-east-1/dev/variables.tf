variable "region" {
  description = "AWS region."
  type        = string
  default     = "us-east-1"
}

variable "cluster_name" {
  description = "EKS cluster name."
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
