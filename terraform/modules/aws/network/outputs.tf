# Outputs are identical whether the VPC was created or supplied, so downstream
# modules (EKS) never need to know which path was taken.

output "vpc_id" {
  description = "ID of the VPC hosting the cluster."
  value       = var.create_vpc ? module.vpc[0].vpc_id : var.existing_vpc_id
}

output "private_subnet_ids" {
  description = "Private subnet IDs for worker nodes."
  value       = var.create_vpc ? module.vpc[0].private_subnets : var.existing_private_subnet_ids
}

output "public_subnet_ids" {
  description = "Public subnet IDs for public-facing load balancers."
  value       = var.create_vpc ? module.vpc[0].public_subnets : var.existing_public_subnet_ids
}
