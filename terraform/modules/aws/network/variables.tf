variable "name" {
  description = "Name prefix for created network resources."
  type        = string
}

variable "vpc_cidr_block" {
  description = "CIDR block for the created VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zone_count" {
  description = "Number of AZs to spread subnets across."
  type        = number
  default     = 3

  validation {
    condition     = var.availability_zone_count >= 2 && var.availability_zone_count <= 4
    error_message = "availability_zone_count must be between 2 and 4."
  }
}

variable "single_nat_gateway" {
  description = "Use one shared NAT gateway (cheaper) vs one per AZ (resilient)."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags applied to created network resources."
  type        = map(string)
  default     = {}
}
