variable "cluster_name" {
  description = "Name of the EKS cluster."
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes control-plane version."
  type        = string
  default     = "1.31"
}

variable "vpc_id" {
  description = "VPC ID to create the cluster in."
  type        = string
}

variable "subnet_ids" {
  description = "Subnet IDs (typically private) for the cluster and nodes."
  type        = list(string)
}

variable "endpoint_public_access" {
  description = "Expose the Kubernetes API endpoint publicly. Disable for private-only clusters."
  type        = bool
  default     = true
}

variable "node_instance_types" {
  description = "EC2 instance types for the managed node group."
  type        = list(string)
  default     = ["t3.large"]
}

variable "node_desired_size" {
  description = "Desired worker node count."
  type        = number
  default     = 3
}

variable "node_min_size" {
  description = "Minimum worker node count (cluster autoscaling floor)."
  type        = number
  default     = 2
}

variable "node_max_size" {
  description = "Maximum worker node count (cluster autoscaling ceiling)."
  type        = number
  default     = 6
}

variable "tags" {
  description = "Tags applied to created cluster resources."
  type        = map(string)
  default     = {}
}
