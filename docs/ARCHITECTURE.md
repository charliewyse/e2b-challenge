# Architecture & Design Decisions

## Goals

From the assignment: a **production-ready**, **portable** (≥2 clouds), **reusable**
deployment of a containerized workload on Kubernetes, treating the image as a workload
shipped to a **remote customer account**. Packaging matters — this is part of the product.

## Layered design

The system is three reusable layers, composed in the environment:

```
network (VPC + subnets, Cloud NAT on GCP)
   └── cluster (EKS / GKE + private node group)
          └── workload (Helm chart via helm_release)   ← cloud-agnostic
```

The network and cluster modules are cloud-specific (EKS and GKE differ materially), but they
expose the **same output contract** — `vpc_id`/`network`, subnet and secondary-range IDs,
`cluster_endpoint`, `cluster_ca_certificate`. Because of that, the cloud-agnostic workload
module and chart deploy onto either cluster with no changes; an environment is simply these
three modules wired together. Keeping the layers separate also keeps each module small and
single-responsibility, and makes the network/cluster reusable beyond this one workload.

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
- **One state per environment** — network + cluster + workload share a single state. A clean
  `terraform apply` brings up the whole stack in one pass: the Helm provider reads the cluster's
  outputs, and because `module.workload` `depends_on` the cluster module, the cluster is fully
  created before the provider is used — so the provider's arguments are known by the time the
  `helm_release` is planned/applied.

## Scaling the state further

One state per environment is the right amount of separation for this scope. At larger scale the
next step is to split cluster and workload into separate states (separate lifecycles → separate
blast radius): the team that owns the cluster and the team that ships the workload move on
different cadences, and a split also makes destroying or replacing the cluster cleaner. The
`<cloud>/<region>/<env>` key scheme already leaves room to add a component segment
(e.g. `aws/us-east-1/dev/cluster` and `.../workload`) when that becomes worthwhile.

## Extending to a third cloud

Add `terraform/modules/azure/network` + `terraform/modules/azure/aks` exposing the same
outputs (`cluster_endpoint`, `cluster_ca_certificate`), an
`terraform/environments/azure/<region>/dev` composition
configuring the Helm provider from AKS, and the workload module + chart are reused
unchanged. (Out of scope here — AWS + GCP only.)
