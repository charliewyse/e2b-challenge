variable "project_id" {
  description = "GCP project ID."
  type        = string
}

variable "region" {
  description = "GCP region (regional cluster)."
  type        = string
}

variable "cluster_name" {
  description = "Name of the GKE cluster."
  type        = string
}

variable "kubernetes_version" {
  description = "Minimum control-plane version."
  type        = string
  default     = "1.31"
}

variable "release_channel" {
  description = "GKE release channel: RAPID, REGULAR, or STABLE."
  type        = string
  default     = "REGULAR"

  validation {
    condition     = contains(["RAPID", "REGULAR", "STABLE"], var.release_channel)
    error_message = "release_channel must be one of RAPID, REGULAR, or STABLE."
  }
}

variable "network" {
  description = "VPC network self_link/name."
  type        = string
}

variable "subnetwork" {
  description = "Subnetwork self_link/name."
  type        = string
}

variable "pods_range_name" {
  description = "Secondary range name for pods."
  type        = string
}

variable "services_range_name" {
  description = "Secondary range name for services."
  type        = string
}

variable "enable_private_nodes" {
  description = "Give nodes internal IPs only (no public IPs). The control-plane endpoint stays public so no VPN/bastion is needed for kubectl."
  type        = bool
  default     = true
}

variable "master_ipv4_cidr_block" {
  description = "RFC1918 /28 for the private control plane. Must not overlap the subnet/pods/services ranges. Only used when enable_private_nodes is true."
  type        = string
  default     = "172.16.0.0/28"
}

variable "node_machine_type" {
  description = "Machine type for cluster nodes."
  type        = string
  default     = "e2-standard-4"
}

variable "node_count" {
  description = "Initial nodes per zone."
  type        = number
  default     = 1
}

variable "node_min_count" {
  description = "Minimum nodes per zone (autoscaling floor)."
  type        = number
  default     = 1
}

variable "node_max_count" {
  description = "Maximum nodes per zone (autoscaling ceiling)."
  type        = number
  default     = 3
}

variable "labels" {
  description = "Labels applied to created cluster resources."
  type        = map(string)
  default     = {}
}
