# sre-workload Helm chart

Production chart for `ghcr.io/e2b-dev/sre-interview`. Installs a Deployment, Service,
HorizontalPodAutoscaler, PodDisruptionBudget, and ServiceAccount with health probes,
a zero-downtime rollout strategy, and a hardened security context.

## Install

```bash
helm install sre-workload ./helm/sre-workload -n e2b --create-namespace
# or via Terraform: terraform/modules/workload (see repo root README)
```

## Key values

| Key | Default | Description |
|-----|---------|-------------|
| `image.repository` | `ghcr.io/e2b-dev/sre-interview` | Image repo |
| `image.tag` | `latest` | **Pin to a digest/version in production** |
| `replicaCount` | `3` | Replicas when autoscaling is off |
| `ports.http` | `8080` | App port (Service target) |
| `ports.internal` | `9090` | Health/probe port |
| `service.type` | `ClusterIP` | `ClusterIP` / `NodePort` / `LoadBalancer` |
| `service.port` | `80` | Service port |
| `rollout.maxSurge` / `maxUnavailable` | `25%` / `0` | Zero-downtime rolling update |
| `rollout.minReadySeconds` | `10` | Stability gate before a pod counts ready |
| `probes.startup.*` | `/ready`, 30×3s | Covers the "starting" 503 boot window |
| `probes.liveness.*` | `/health` | Restart-on-hang |
| `probes.readiness.*` | `/ready` | Gate traffic until warm |
| `resources.requests/limits` | 100m/64Mi, –/128Mi | No CPU limit (avoid CFS throttling) |
| `autoscaling.enabled` | `true` | HPA on/off |
| `autoscaling.minReplicas` / `maxReplicas` | `3` / `10` | HPA bounds |
| `autoscaling.targetCPUUtilizationPercentage` | `70` | HPA CPU target |
| `pdb.enabled` / `minAvailable` | `true` / `2` | Disruption budget |
| `podSecurityContext` / `containerSecurityContext` | hardened | non-root, RO rootfs, drop ALL caps |
| `topologySpreadConstraints.*` | enabled, hostname | Spread replicas across nodes |
| `serviceAccount.annotations` | `{}` | IRSA role ARN / GCP Workload Identity |
| `extraEnv` | `[]` | Extra container env vars |

See [`values.yaml`](values.yaml) for the complete, commented set.

## Probe rationale

The image's `/ready` (and briefly `/health`) return `503 "starting"` during boot, then
`200 "ok"`. The **startupProbe** gives the container up to ~90s to warm up before the
liveness probe can act, so a slow start is never mistaken for a crash. Readiness gates
Service traffic until the app reports ready.
