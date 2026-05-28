locals {
  labels = {
    environment = "dev"
    project     = "e2b-challenge"
    managed-by  = "terraform"
  }
}

module "network" {
  source = "../../../../modules/gcp/network"

  name   = var.cluster_name
  region = var.region
}

module "gke" {
  source = "../../../../modules/gcp/gke"

  project_id          = var.project_id
  region              = var.region
  cluster_name        = var.cluster_name
  network             = module.network.network
  subnetwork          = module.network.subnetwork
  pods_range_name     = module.network.pods_range_name
  services_range_name = module.network.services_range_name

  labels = local.labels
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

  depends_on = [module.gke]
}
