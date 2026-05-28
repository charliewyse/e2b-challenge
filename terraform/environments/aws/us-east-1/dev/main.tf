locals {
  tags = {
    Environment = "dev"
    Project     = "e2b-challenge"
    ManagedBy   = "terraform"
  }
}

module "network" {
  source = "../../../../modules/aws/network"

  name = var.cluster_name

  tags = local.tags
}

module "eks" {
  source = "../../../../modules/aws/eks"

  cluster_name = var.cluster_name
  vpc_id       = module.network.vpc_id
  subnet_ids   = module.network.private_subnet_ids

  tags = local.tags
}

module "workload" {
  source = "../../../../modules/workload"

  namespace    = var.namespace
  service_type = var.service_type

  image = {
    tag = var.app_image_tag
  }

  autoscaling = {
    enabled      = true
    min_replicas = 3
    max_replicas = 10
    target_cpu   = 70
  }

  # Ensure the cluster (and its nodes) exist before the chart is installed.
  depends_on = [module.eks]
}
