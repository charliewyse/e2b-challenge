resource "google_container_cluster" "primary" {
  count    = var.create_cluster ? 1 : 0
  name     = var.cluster_name
  location = var.region
  project  = var.project_id

  network    = var.network
  subnetwork = var.subnetwork

  # Node pools are managed separately, so drop the default pool.
  remove_default_node_pool = true
  initial_node_count       = 1

  networking_mode    = "VPC_NATIVE"
  min_master_version = var.kubernetes_version

  ip_allocation_policy {
    cluster_secondary_range_name  = var.pods_range_name
    services_secondary_range_name = var.services_range_name
  }

  release_channel {
    channel = var.release_channel
  }

  # Private nodes (internal IPs only). enable_private_endpoint = false keeps the control-plane
  # API endpoint public, so kubectl/Terraform reach it without a VPN or bastion. Egress for the
  # private nodes is provided by Cloud NAT in the network module.
  dynamic "private_cluster_config" {
    for_each = var.enable_private_nodes ? [1] : []
    content {
      enable_private_nodes    = true
      enable_private_endpoint = false
      master_ipv4_cidr_block  = var.master_ipv4_cidr_block
    }
  }

  # Keyless pod-to-GCP auth.
  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }

  resource_labels = var.labels
}

resource "google_container_node_pool" "primary" {
  count    = var.create_cluster ? 1 : 0
  name     = "${var.cluster_name}-pool"
  location = var.region
  project  = var.project_id
  cluster  = google_container_cluster.primary[0].name

  node_count = var.node_count

  autoscaling {
    min_node_count = var.node_min_count
    max_node_count = var.node_max_count
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  node_config {
    machine_type = var.node_machine_type

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform",
    ]

    workload_metadata_config {
      mode = "GKE_METADATA"
    }

    labels = var.labels
  }
}

# Bring-your-own: look up an existing cluster the customer already operates.
data "google_container_cluster" "existing" {
  count    = var.create_cluster ? 0 : 1
  name     = var.cluster_name
  location = var.region
  project  = var.project_id
}

locals {
  cluster_endpoint = var.create_cluster ? google_container_cluster.primary[0].endpoint : data.google_container_cluster.existing[0].endpoint
  cluster_ca       = var.create_cluster ? google_container_cluster.primary[0].master_auth[0].cluster_ca_certificate : data.google_container_cluster.existing[0].master_auth[0].cluster_ca_certificate
}
