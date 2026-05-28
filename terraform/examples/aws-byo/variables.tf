variable "region" {
  description = "AWS region of the existing cluster."
  type        = string
  default     = "us-east-1"
}

variable "cluster_name" {
  description = "Name of the customer's existing EKS cluster."
  type        = string
}

variable "namespace" {
  description = "Namespace to deploy the workload into."
  type        = string
  default     = "e2b"
}

variable "app_image_tag" {
  description = "Image tag of the workload to deploy."
  type        = string
  default     = "latest"
}

variable "service_type" {
  description = "Workload Service type. ClusterIP keeps it internal to the customer's cluster."
  type        = string
  default     = "ClusterIP"
}
