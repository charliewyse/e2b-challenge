variable "name" {
  description = "Name prefix for created network resources."
  type        = string
}

variable "region" {
  description = "Region for the created subnet."
  type        = string
}

variable "subnet_cidr_block" {
  description = "Primary CIDR block for the cluster subnet (node IPs)."
  type        = string
  default     = "10.10.0.0/20"
}

variable "pods_cidr_block" {
  description = "Secondary range for pods (VPC-native)."
  type        = string
  default     = "10.20.0.0/16"
}

variable "services_cidr_block" {
  description = "Secondary range for services (VPC-native)."
  type        = string
  default     = "10.30.0.0/20"
}
