resource "google_compute_network" "vpc" {
  count                   = var.create_network ? 1 : 0
  name                    = "${var.name}-vpc"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "cluster" {
  count         = var.create_network ? 1 : 0
  name          = "${var.name}-subnet"
  region        = var.region
  network       = google_compute_network.vpc[0].id
  ip_cidr_range = var.subnet_cidr_block

  # Secondary ranges back VPC-native (alias IP) pod and service addressing.
  secondary_ip_range {
    range_name    = "pods"
    ip_cidr_range = var.pods_cidr_block
  }

  secondary_ip_range {
    range_name    = "services"
    ip_cidr_range = var.services_cidr_block
  }
}

# Private GKE nodes have no external IPs, so they need Cloud NAT for outbound internet
# (e.g. pulling the workload image). Created only when we manage the network; a BYO network
# is expected to provide its own egress.
resource "google_compute_router" "router" {
  count   = var.create_network ? 1 : 0
  name    = "${var.name}-router"
  region  = var.region
  network = google_compute_network.vpc[0].id
}

resource "google_compute_router_nat" "nat" {
  count                              = var.create_network ? 1 : 0
  name                               = "${var.name}-nat"
  router                             = google_compute_router.router[0].name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}
