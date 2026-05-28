variable "release_name" {
  description = "Helm release name."
  type        = string
  default     = "sre-workload"
}

variable "namespace" {
  description = "Namespace to deploy the workload into."
  type        = string
  default     = "e2b"
}

variable "create_namespace" {
  description = "Create the namespace if it does not exist."
  type        = bool
  default     = true
}

variable "chart" {
  description = "Chart location. Defaults to the bundled local chart; set to a repo URL + chart_version for a remote registry."
  type        = string
  default     = null
}

variable "chart_version" {
  description = "Chart version to install (only meaningful for remote charts)."
  type        = string
  default     = null
}

variable "image" {
  description = "Container image to deploy. Pin tag to an immutable digest/tag in production."
  type = object({
    repository = optional(string, "ghcr.io/e2b-dev/sre-interview")
    tag        = optional(string, "latest")
  })
  default = {}
}

variable "replica_count" {
  description = "Fixed replica count, used only when autoscaling.enabled is false."
  type        = number
  default     = 3
}

variable "autoscaling" {
  description = "Horizontal Pod Autoscaler configuration."
  type = object({
    enabled      = optional(bool, true)
    min_replicas = optional(number, 3)
    max_replicas = optional(number, 10)
    target_cpu   = optional(number, 70)
  })
  default = {}
}

variable "service_type" {
  description = "Kubernetes Service type (ClusterIP, NodePort, LoadBalancer)."
  type        = string
  default     = "ClusterIP"

  validation {
    condition     = contains(["ClusterIP", "NodePort", "LoadBalancer"], var.service_type)
    error_message = "service_type must be one of ClusterIP, NodePort, or LoadBalancer."
  }
}

variable "resources" {
  description = "Container resource requests/limits."
  type = object({
    requests = optional(object({
      cpu    = optional(string, "100m")
      memory = optional(string, "64Mi")
    }), {})
    limits = optional(object({
      memory = optional(string, "128Mi")
    }), {})
  })
  default = {}
}

variable "service_account_annotations" {
  description = "Annotations for the workload ServiceAccount (e.g. IRSA role ARN or GCP Workload Identity)."
  type        = map(string)
  default     = {}
}

variable "extra_set" {
  description = "Additional Helm values as a flat map of key => value (Helm --set syntax keys)."
  type        = map(string)
  default     = {}
}

variable "values_yaml" {
  description = "Raw YAML string merged as an additional Helm values file (escape hatch for advanced config)."
  type        = string
  default     = null
}

variable "wait_timeout_seconds" {
  description = "Seconds Helm waits for the release to become ready before failing (and rolling back)."
  type        = number
  default     = 600
}
