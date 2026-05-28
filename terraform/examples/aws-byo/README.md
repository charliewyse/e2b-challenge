# Example: deploy the workload into a customer's existing EKS cluster

This root configuration deploys **only the workload** (the Helm chart) into an EKS
cluster the customer already operates. It creates no VPC and no cluster, and keeps
its **own Terraform state**, separate from whatever manages the cluster.

This is the "drop our product into your account" packaging path.

## Prerequisites

- An existing EKS cluster and AWS credentials with access to it.
- Your identity must have Kubernetes RBAC permission to install the release
  (e.g. an EKS access entry granting it cluster-admin or a scoped role).

## Usage

```bash
cd terraform/examples/aws-byo
# Backend bucket is preset to e2b-challenge-terraform-state (or remove the backend block for local state).
terraform init
terraform apply -var cluster_name=<existing-cluster> -var region=<region>
```

To target a specific namespace or pin the image:

```bash
terraform apply \
  -var cluster_name=prod-eks \
  -var namespace=e2b \
  -var app_image_tag=sha-abc123
```
