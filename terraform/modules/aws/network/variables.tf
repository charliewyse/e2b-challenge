variable "create_vpc" {
  description = "If true, create a VPC and subnets. If false, use the existing_* inputs (bring-your-own VPC)."
  type        = bool
  default     = true
}

variable "name" {
  description = "Name prefix for created network resources."
  type        = string
}

variable "vpc_cidr_block" {
  description = "CIDR block for the created VPC. Ignored when create_vpc is false."
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zone_count" {
  description = "Number of AZs to spread subnets across. Ignored when create_vpc is false."
  type        = number
  default     = 3

  validation {
    condition     = var.availability_zone_count >= 2 && var.availability_zone_count <= 4
    error_message = "availability_zone_count must be between 2 and 4."
  }
}

variable "single_nat_gateway" {
  description = "Use one shared NAT gateway (cheaper) vs one per AZ (resilient). Ignored when create_vpc is false."
  type        = bool
  default     = true
}

variable "existing_vpc_id" {
  description = "ID of an existing VPC to deploy into. Required when create_vpc is false."
  type        = string
  default     = null
}

variable "existing_private_subnet_ids" {
  description = "Existing private subnet IDs (for worker nodes). Required when create_vpc is false."
  type        = list(string)
  default     = []
}

variable "existing_public_subnet_ids" {
  description = "Existing public subnet IDs (for public load balancers). Optional when create_vpc is false."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Tags applied to created network resources."
  type        = map(string)
  default     = {}
}
