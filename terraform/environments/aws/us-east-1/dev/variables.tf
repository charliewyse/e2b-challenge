variable "region" {
  description = "AWS region."
  type        = string
  default     = "us-east-1"
}

variable "cluster_name" {
  description = "EKS cluster name (created, or looked up when create_cluster is false)."
  type        = string
  default     = "e2b-dev"
}

# --- Bring-your-own toggles -------------------------------------------------

variable "create_vpc" {
  description = "Create a VPC, or bring your own via existing_* inputs."
  type        = bool
  default     = true
}

variable "create_cluster" {
  description = "Create an EKS cluster, or connect to an existing one by name."
  type        = bool
  default     = true
}

variable "existing_vpc_id" {
  description = "Existing VPC ID (when create_vpc = false)."
  type        = string
  default     = null
}

variable "existing_private_subnet_ids" {
  description = "Existing private subnet IDs (when create_vpc = false)."
  type        = list(string)
  default     = []
}

variable "existing_public_subnet_ids" {
  description = "Existing public subnet IDs (when create_vpc = false)."
  type        = list(string)
  default     = []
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
