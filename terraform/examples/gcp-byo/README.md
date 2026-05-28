# Example: deploy the workload into a customer's existing GKE cluster

This root configuration deploys **only the workload** (the Helm chart) into a GKE
cluster the customer already operates. It creates no VPC and no cluster, and keeps
its **own Terraform state**, separate from whatever manages the cluster.

## Prerequisites

- An existing GKE cluster and a gcloud identity with access to it
  (`roles/container.developer` or finer-grained RBAC to install the release).
- `gcloud auth application-default login` completed.

## Usage

```bash
cd terraform/examples/gcp-byo
# Backend bucket is preset to e2b-challenge-terraform-state (or remove the backend block for local state).
terraform init
terraform apply \
  -var project_id=<project> \
  -var cluster_name=<existing-cluster> \
  -var region=<region>
```
