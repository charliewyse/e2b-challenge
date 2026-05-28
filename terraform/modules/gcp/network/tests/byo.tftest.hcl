# Verifies the bring-your-own path for GCP: create_network = false creates nothing and
# passes the caller-supplied network/subnetwork/range names straight through.

mock_provider "google" {}

run "byo_network_passes_through" {
  command = plan

  variables {
    create_network               = false
    name                         = "test"
    region                       = "us-central1"
    existing_network             = "projects/p/global/networks/my-vpc"
    existing_subnetwork          = "projects/p/regions/us-central1/subnetworks/my-subnet"
    existing_pods_range_name     = "pods"
    existing_services_range_name = "services"
  }

  assert {
    condition     = output.network == "projects/p/global/networks/my-vpc"
    error_message = "BYO network must equal existing_network"
  }

  assert {
    condition     = output.subnetwork == "projects/p/regions/us-central1/subnetworks/my-subnet"
    error_message = "BYO subnetwork must pass through"
  }

  assert {
    condition     = output.pods_range_name == "pods" && output.services_range_name == "services"
    error_message = "BYO secondary range names must pass through"
  }
}
