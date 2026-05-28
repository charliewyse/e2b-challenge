locals {
  labels = {
    environment = "dev"
    project     = "e2b-challenge"
    managed-by  = "terraform"
  }
}

module "network" {
  source = "../../../../modules/gcp/network"

  create_network               = var.create_network
  name                         = var.cluster_name
  region                       = var.region
  existing_network             = var.existing_network
  existing_subnetwork          = var.existing_subnetwork
  existing_pods_range_name     = var.existing_pods_range_name
  existing_services_range_name = var.existing_services_range_name
}

module "gke" {
  source = "../../../../modules/gcp/gke"

  create_cluster      = var.create_cluster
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
