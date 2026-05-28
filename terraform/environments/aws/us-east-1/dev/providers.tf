provider "aws" {
  region = var.region
}

# The Helm provider authenticates to the cluster with a short-lived token minted
# by the AWS CLI at apply time (exec plugin) — no long-lived token in state.
provider "helm" {
  kubernetes {
    host                   = module.eks.cluster_endpoint
    cluster_ca_certificate = base64decode(module.eks.cluster_ca_certificate)

    exec {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = ["eks", "get-token", "--cluster-name", module.eks.cluster_name, "--region", var.region]
    }
  }
}
