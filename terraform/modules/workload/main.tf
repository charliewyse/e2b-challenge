locals {
  # Default to the chart bundled in this repo (terraform/modules/workload -> ../../../helm/sre-workload).
  chart_path = coalesce(var.chart, "${path.module}/../../../helm/sre-workload")

  # Typed knobs mapped to Helm --set keys. Strings so set{} accepts them verbatim.
  base_set = {
    "image.repository"                           = var.image.repository
    "image.tag"                                  = var.image.tag
    "replicaCount"                               = tostring(var.replica_count)
    "service.type"                               = var.service_type
    "autoscaling.enabled"                        = tostring(var.autoscaling.enabled)
    "autoscaling.minReplicas"                    = tostring(var.autoscaling.min_replicas)
    "autoscaling.maxReplicas"                    = tostring(var.autoscaling.max_replicas)
    "autoscaling.targetCPUUtilizationPercentage" = tostring(var.autoscaling.target_cpu)
    "resources.requests.cpu"                     = var.resources.requests.cpu
    "resources.requests.memory"                  = var.resources.requests.memory
    "resources.limits.memory"                    = var.resources.limits.memory
  }

  all_set = merge(local.base_set, var.extra_set)
}

resource "helm_release" "this" {
  name             = var.release_name
  namespace        = var.namespace
  create_namespace = var.create_namespace

  chart   = local.chart_path
  version = var.chart_version

  # Production rollout safety: block until healthy, auto-roll-back and clean up on failure.
  atomic          = true
  cleanup_on_fail = true
  wait            = true
  timeout         = var.wait_timeout_seconds

  # ServiceAccount annotations (IRSA / Workload Identity) require a YAML block, not flat --set.
  values = compact([
    length(var.service_account_annotations) > 0 ? yamlencode({
      serviceAccount = { annotations = var.service_account_annotations }
    }) : "",
    var.values_yaml,
  ])

  dynamic "set" {
    for_each = local.all_set
    content {
      name  = set.key
      value = set.value
    }
  }
}
