# Architecture & Design Decisions

## Goals

From the assignment: a **production-ready**, **portable** (≥2 clouds), **reusable**
deployment of a containerized workload on Kubernetes, treating the image as a workload
shipped to a **remote customer account**. Customers may already own a VPC and/or cluster,
or expect us to provision them. Packaging matters — this is part of the product.

## Layered, create-or-BYO design

The system is three layers, each a reusable module with a `create_*` toggle:

```
network (create VPC | BYO VPC)
   └── cluster (create EKS/GKE | BYO cluster)
          └── workload (Helm chart via helm_release)   ← cloud-agnostic
```

Each module exposes **identical outputs regardless of the create/BYO path**, so the layer
above never branches on it. Example (AWS network):

```hcl
output "vpc_id" {
  value = var.create_vpc ? module.vpc[0].vpc_id : var.existing_vpc_id
}
```

This is what makes one composition serve all four customer situations:

| create_vpc / create_network | create_cluster | Customer situation |
|------|------|--------------------|
| true | true | We provision everything |
| false | true | Customer has a VPC; we add the cluster + workload |
| true | false | (uncommon) we add a VPC; cluster pre-exists |
| false | false | Customer has VPC + cluster; we deploy **only the workload** |

The `examples/*-byo` roots are the last row as a dedicated, separately-stated deliverable.

## Why a Helm chart for the workload

Packaging is explicitly part of the product. A versioned Helm chart is:

- **Distributable** — push to an OCI/Helm registry, version it independently of infra.
- **Standalone-installable** — a customer can `helm install` without Terraform.
- **Self-documenting** — `values.yaml` is the workload's public contract.

Terraform installs it via `helm_release` (`terraform/modules/workload`) with `atomic = true` and
`cleanup_on_fail = true`, so a failed rollout automatically rolls back rather than leaving
a half-applied release.

## Workload definition (chart)

Driven by what the image actually does (see the workload table in the README):

- **Health** — `startupProbe` and `readinessProbe` hit `:9090/ready`; `livenessProbe`
  hits `:9090/health`. The startup probe (≈90s budget) covers the "starting" 503 window
  so a slow boot is never mistaken for a crash.
- **Rollout** — `RollingUpdate` with `maxUnavailable: 0` and `maxSurge: 25%` for
  zero-downtime deploys; `minReadySeconds` and `progressDeadlineSeconds` bound the rollout.
- **Autoscaling** — `HorizontalPodAutoscaler` (CPU target, min/max replicas) for pods,
  plus cluster/node-pool autoscaling at the infra layer for nodes.
- **Resilience** — `PodDisruptionBudget` (`minAvailable`) protects capacity during node
  drains/upgrades; `topologySpreadConstraints` spread replicas across nodes.
- **Security** — non-root (uid 65532), read-only root filesystem, all capabilities
  dropped, `seccompProfile: RuntimeDefault`, no privilege escalation, SA token not
  auto-mounted. Verified the image runs cleanly under these constraints.

## Cluster authentication

The Helm/Kubernetes provider authenticates with **short-lived tokens minted at apply
time**, never long-lived credentials in state:

- **AWS** — `exec` plugin calling `aws eks get-token`.
- **GCP** — `data.google_client_config` access token.

## State strategy

- **Remote state per environment** — S3 (`use_lockfile`, 1.10+) on AWS, GCS on GCP, both
  encrypted/versioned with locking, in the `e2b-challenge-terraform-state` bucket. State is
  keyed by `<cloud>/<region>/<env>` (`aws/us-east-1/dev`, `gcp/us-central1/dev`), matching
  the `terraform/environments/<cloud>/<region>/<env>/` directory layout — so adding a region
  (`aws/eu-west-1/dev`) or environment (`aws/us-east-1/prod`) is a directory copy with an
  isolated state and no key collision.
- **Separate states for separate lifecycles** — the `examples/*-byo` roots keep the
  workload's state apart from the cluster's. This is the recommended production split: the
  team that owns the cluster and the team that ships the workload upgrade on different
  cadences and shouldn't share a state file or blast radius.
- The full-stack `environments/*` keep cluster + workload in one state for convenience in
  the "create everything" case, at the cost of the first-apply ordering caveat below.

## Known tradeoff: provider config from same-apply outputs

The full-stack compositions configure the Helm provider from cluster outputs created in
the same apply. Terraform cannot configure a provider from values that don't yet exist on
a clean run, so the first apply provisions the cluster via `-target` before the workload.
The production-clean alternative — used by `examples/*-byo` — is to keep the workload in a
separate state that reads the cluster via remote-state/data sources. Both are provided so
the tradeoff is explicit and the reviewer can see the better pattern in use.

## Extending to a third cloud

Add `terraform/modules/azure/network` + `terraform/modules/azure/aks` exposing the same
outputs (`cluster_endpoint`, `cluster_ca_certificate`), an
`terraform/environments/azure/<region>/dev` composition
configuring the Helm provider from AKS, and the workload module + chart are reused
unchanged. (Out of scope here — AWS + GCP only.)
