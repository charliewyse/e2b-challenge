variable "create_cluster" {
  description = "If true, provision and manage an EKS cluster. If false, look up an existing one (bring-your-own cluster)."
  type        = bool
  default     = true
}

variable "cluster_name" {
  description = "Name of the EKS cluster (created or existing)."
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes control-plane version. Ignored when create_cluster is false."
  type        = string
  default     = "1.31"
}

variable "vpc_id" {
  description = "VPC ID to create the cluster in. Required when create_cluster is true."
  type        = string
  default     = null
}

variable "subnet_ids" {
  description = "Subnet IDs (typically private) for the cluster and nodes. Required when create_cluster is true."
  type        = list(string)
  default     = []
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
