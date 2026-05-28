variable "create_network" {
  description = "If true, create a VPC, subnet, and secondary ranges. If false, use the existing_* inputs (bring-your-own VPC)."
  type        = bool
  default     = true
}

variable "name" {
  description = "Name prefix for created network resources."
  type        = string
}

variable "region" {
  description = "Region for the created subnet."
  type        = string
}

variable "subnet_cidr_block" {
  description = "Primary CIDR block for the cluster subnet (node IPs). Ignored when create_network is false."
  type        = string
  default     = "10.10.0.0/20"
}

variable "pods_cidr_block" {
  description = "Secondary range for pods (VPC-native). Ignored when create_network is false."
  type        = string
  default     = "10.20.0.0/16"
}

variable "services_cidr_block" {
  description = "Secondary range for services (VPC-native). Ignored when create_network is false."
  type        = string
  default     = "10.30.0.0/20"
}

variable "existing_network" {
  description = "Existing VPC self_link/name. Required when create_network is false."
  type        = string
  default     = null
}

variable "existing_subnetwork" {
  description = "Existing subnetwork self_link/name. Required when create_network is false."
  type        = string
  default     = null
}

variable "existing_pods_range_name" {
  description = "Name of the existing secondary range for pods. Required when create_network is false."
  type        = string
  default     = null
}

variable "existing_services_range_name" {
  description = "Name of the existing secondary range for services. Required when create_network is false."
  type        = string
  default     = null
}
