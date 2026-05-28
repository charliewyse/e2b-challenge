provider "google" {
  project = var.project_id
  region  = var.region
}

# Connect to the customer's existing GKE cluster (no infrastructure is created).
module "cluster" {
  source = "../../modules/gcp/gke"

  create_cluster = false
  project_id     = var.project_id
  region         = var.region
  cluster_name   = var.cluster_name
}

data "google_client_config" "current" {}

provider "helm" {
  kubernetes {
    host                   = "https://${module.cluster.cluster_endpoint}"
    cluster_ca_certificate = base64decode(module.cluster.cluster_ca_certificate)
    token                  = data.google_client_config.current.access_token
  }
}

module "workload" {
  source = "../../modules/workload"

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
}
