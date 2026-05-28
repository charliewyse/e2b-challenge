provider "google" {
  project = var.project_id
  region  = var.region
}

# Short-lived OAuth token for the active gcloud identity, used by the Helm provider.
data "google_client_config" "current" {}

provider "helm" {
  kubernetes {
    host                   = "https://${module.gke.cluster_endpoint}"
    cluster_ca_certificate = base64decode(module.gke.cluster_ca_certificate)
    token                  = data.google_client_config.current.access_token
  }
}
