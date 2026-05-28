# E2B SRE — Multi-Cloud Production Kubernetes Deployment

Production-ready, portable infrastructure for running the containerized workload
[`ghcr.io/e2b-dev/sre-interview`](https://ghcr.io/e2b-dev/sre-interview) on Kubernetes,
provisioned with Terraform, on **AWS (EKS)** and **GCP (GKE)**.

The same workload deploys to either cloud with **no code changes** — only a different
environment directory. It is packaged as a versioned **Helm chart** and installed by a
reusable Terraform module, so a customer can also `helm install` it standalone. Every
layer (network, cluster, workload) can either be **created by us** or **point at the
customer's existing infrastructure**, because customers shipping a product into their own
account rarely start from a blank slate.

> This README is written to be read end-to-end. It explains not just *how* to run it but
> *why* each decision was made. For day-2 runbooks see [docs/OPERATIONS.md](docs/OPERATIONS.md);
> for deeper architecture notes see [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

---

## Contents

1. [How it maps to the assignment](#how-it-maps-to-the-assignment)
2. [Architecture at a glance](#architecture-at-a-glance)
3. [Repository layout](#repository-layout)
4. [Network architecture (the network map)](#network-architecture-the-network-map)
5. [The workload (discovered, not assumed)](#the-workload-discovered-not-assumed)
6. [Security model](#security-model)
7. [Design decisions & rationale](#design-decisions--rationale)
8. [Setup instructions](#setup-instructions)
9. [First-apply ordering (read before applying)](#first-apply-ordering-read-before-applying)
10. [Validating & operating](#validating--operating)
11. [Known gaps & next steps](#known-gaps--next-steps)

---

## How it maps to the assignment

| Requirement | How it's delivered |
|---|---|
| Containerized workload on Kubernetes | Helm chart `helm/sre-workload` deployed to EKS/GKE |
| Terraform, ≥ 2 major clouds, minimal changes | Identical workload module + chart on **AWS and GCP**; only the env directory differs |
| Reusable modules **and** states | 3-layer module design; remote state per `<cloud>/<region>/<env>` plus a separate workload-only state for BYO |
| Health checks | startup / liveness / readiness probes derived from probing the real image |
| Rollout strategy | `RollingUpdate`, `maxUnavailable: 0`, `minReadySeconds`, `progressDeadlineSeconds` |
| Autoscaling | Horizontal Pod Autoscaler (pods) **and** node-group / node-pool autoscaling (nodes) |
| Customer may bring a VPC, or want one created | `create_vpc` / `create_network` toggle in the network module |
| Customer may bring a cluster, or want one created | `create_cluster` toggle in the cluster module |
| Packaging matters (product offering) | Versioned, standalone-installable Helm chart with a documented values contract |
| Shipped to a remote customer account | Short-lived token auth (no stored creds), hardened pods, least-privilege defaults |

---

## Architecture at a glance

Three independently-reusable layers. Each has a **create** path *and* a **bring-your-own
(BYO)** path, selected by a single boolean:

| Layer | AWS module | GCP module | Create | BYO |
|-------|-----------|-----------|--------|-----|
| **Network** | `terraform/modules/aws/network` | `terraform/modules/gcp/network` | VPC + subnets | use existing VPC/subnets |
| **Cluster** | `terraform/modules/aws/eks` | `terraform/modules/gcp/gke` | managed cluster + nodes | connect to existing cluster |
| **Workload** | `terraform/modules/workload` → `helm/sre-workload` | *(same, cloud-agnostic)* | install chart | install chart |

```
 customer situation        create_vpc / create_cluster        what we manage
 ────────────────────────  ─────────────────────────────────  ──────────────────────────
 "set it all up for us"     true  / true                        VPC + cluster + workload
 "we have a VPC"            false / true                        cluster + workload
 "we have a cluster"        false / false                       workload only
 "we have everything"       false / false (examples/*-byo)      workload only, separate state
```

Because the two toggles are independent, **all four situations are handled by configuration
alone** — no code forks. Each module exposes *identical outputs* on both the create and BYO
paths, so the layer above never has to know which path was taken.

---

## Repository layout

```
helm/
  sre-workload/                      Helm chart: Deployment, Service, HPA, PDB,
                                     ServiceAccount, probes, hardened securityContext
terraform/
  bootstrap/
    aws/  gcp/                       One-time: create the hardened remote-state buckets
  modules/
    aws/network   aws/eks            Create-or-BYO VPC and EKS
    gcp/network   gcp/gke            Create-or-BYO VPC and GKE
    workload/                        Cloud-agnostic helm_release wrapper around the chart
  environments/                      Full-stack compositions, one remote state each
    aws/us-east-1/dev/               Path is <cloud>/<region>/<env>. Add a region by
    gcp/us-central1/dev/             copying the dir (e.g. aws/eu-west-1/dev).
  examples/
    aws-byo   gcp-byo                Workload-only into an existing cluster (separate state)
docs/                                ARCHITECTURE.md, OPERATIONS.md
```

The `<cloud>/<region>/<env>` directory path is mirrored by the remote-state key, so adding a
region or environment is a directory copy with an isolated state and **no key collision** —
this is the "ready to scale to multiple regions" property.

---

## Network architecture (the network map)

### AWS (EKS)

A dedicated VPC across **3 availability zones**. Worker nodes live in **private** subnets
(no public IPs); only load balancers and the NAT gateway touch the public subnets.

```
                                  ▲  Internet
                                  │
                       ┌──────────┴───────────┐
                       │   Internet Gateway    │
                       └──────────┬───────────┘
  VPC  10.0.0.0/16                │
  ┌───────────────────────────────┼──────────────────────────────────────────────┐
  │  PUBLIC subnets  (one per AZ, /24)   tag: kubernetes.io/role/elb               │
  │  10.0.48.0/24    10.0.49.0/24    10.0.50.0/24                                   │
  │      • NAT Gateway (single by default)     • public LoadBalancers (ELB/NLB)    │
  │              │ egress                                  ▲                        │
  │              ▼                                         │ traffic in            │
  │  ┌──────────────────────────────────────────────────────────────────────┐    │
  │  │ PRIVATE subnets (one per AZ, /20)   tag: kubernetes.io/role/internal-elb│    │
  │  │ 10.0.0.0/20     10.0.16.0/20     10.0.32.0/20                           │    │
  │  │     EKS managed worker nodes (NO public IP)                            │    │
  │  │        └── Pods: sre-workload  (3+ replicas, HPA-driven)               │    │
  │  └──────────────────────────────────────────────────────────────────────┘    │
  └────────────────────────────────────────────────────────────────────────────-─┘

  EKS control plane = AWS-managed.  Public API endpoint (toggle: endpoint_public_access)
  reached by kubectl / Terraform via short-lived `aws eks get-token`.
```

- **Why nodes in private subnets:** worker nodes have no inbound path from the internet;
  ingress arrives only through a load balancer placed in the public subnets. This is the
  standard production posture.
- **Why subnet tags:** `kubernetes.io/role/elb` (public) and `internal-elb` (private) let the
  in-cluster load-balancer controller auto-discover where to place internet-facing vs internal
  load balancers — no hard-coded subnet IDs.
- **Why a single NAT gateway by default:** cost. One NAT serves all AZs in non-prod. The
  module exposes `single_nat_gateway = false` to switch to one-NAT-per-AZ for AZ-resilient
  egress in production.

### GCP (GKE)

A custom (non-default) VPC with a **VPC-native** cluster: pods and services get real routable
IP space via *secondary ranges*, which is the modern, alias-IP networking model.

```
                                  ▲  Internet
                                  │
  VPC  (custom: e2b-dev-vpc, auto_create_subnetworks = false)
  ┌───────────────────────────────┼──────────────────────────────────────────────┐
  │  Cloud Router + Cloud NAT ◄────┘ egress for private nodes (no external IPs)     │
  │            ▲                                                                     │
  │  Subnet  e2b-dev-subnet   (region us-central1)                                 │
  │     primary   10.10.0.0/20      → node IPs (PRIVATE / internal only)            │
  │     secondary "pods"     10.20.0.0/16   ┐ VPC-native alias IP ranges            │
  │     secondary "services" 10.30.0.0/20   ┘ (pods/services are first-class IPs)   │
  │                                                                                 │
  │     GKE node pool (e2-standard-4, autoscale 1–3 / zone, auto-repair/upgrade)    │
  │        private nodes: enable_private_nodes = true                               │
  │        └── Pods: sre-workload  (3+ replicas, HPA-driven)                        │
  │                 │                                                               │
  │                 └── Service (LoadBalancer) ──► Google Cloud Load Balancer ──► ▲ │
  └────────────────────────────────────────────────────────────────────────────-─┘

  GKE control plane = Google-managed, REGIONAL (HA across zones).
  Endpoint is PUBLIC (enable_private_endpoint = false) → kubectl/Terraform need no VPN.
  Workload Identity: Kubernetes SA ⇄ GCP IAM, keyless (no service-account JSON keys).
```

- **Why private nodes + public endpoint:** worker nodes get internal IPs only (no public
  attack surface; outbound via Cloud NAT), while the control-plane API endpoint stays public so
  operators and CI reach it without a VPN or bastion. This mirrors the AWS posture (private
  nodes, public IAM-authenticated API).
- **Why VPC-native (alias IPs):** pods route natively within the VPC, integrate cleanly with
  Cloud LB/NEGs, and avoid the scaling limits of route-based clusters. It's the GKE default
  best practice.
- **Why a regional cluster:** the control plane is replicated across zones in the region, so a
  single-zone outage doesn't take down the API server.
- **Why Workload Identity:** pods authenticate to Google APIs as an IAM identity without any
  exported service-account key — the keyless equivalent of AWS IRSA.

### Where the two clouds are deliberately the same

The CIDR plans differ, but the *shape* is identical: a private-by-default node network, a
managed (HA) control plane, autoscaling node groups, and a cloud load balancer as the single
ingress point. That symmetry is what lets the **same workload module and chart** target both.

---

## The workload (discovered, not assumed)

Before writing any health checks I ran the image and probed it, rather than guessing. The
probe configuration is driven by what the binary actually does:

| Property | Value | How it's used |
|----------|-------|---------------|
| App port | `8080` (`PORT`) | Service target port (serves `200 "ok"`) |
| Internal port | `9090` (`INTERNAL_PORT`) | health/probe endpoints |
| Liveness | `GET :9090/health` | restart a hung container |
| Readiness | `GET :9090/ready` → `503 "starting"` then `200 "ok"` | gate traffic until warm |
| Startup | both health endpoints return `503` during boot | `startupProbe` covers slow starts |
| Security posture | runs cleanly as non-root, read-only rootfs, all caps dropped | enforced via securityContext |

**Probe rationale:** because `/ready` (and briefly `/health`) report `503 "starting"` during
boot, a naïve liveness probe would *kill the pod mid-startup*. The chart uses a **startupProbe**
(≈90s budget) that must pass before liveness/readiness take over — so a slow cold start is never
mistaken for a crash, and traffic is only routed once the app reports ready.

---

## Security model

Security is layered from the container outward. Everything below is in the code today unless
explicitly listed under [Known gaps](#known-gaps--next-steps).

### 1. Workload / pod hardening (chart `securityContext`)

Verified the image runs under all of these before enabling them:

| Control | Setting | Why |
|---|---|---|
| Non-root | `runAsNonRoot: true`, `runAsUser/Group: 65532` | a container breakout starts unprivileged |
| Read-only root FS | `readOnlyRootFilesystem: true` | tamper-resistant; no writing the binary or dropping tools |
| Drop capabilities | `capabilities.drop: [ALL]` | removes every Linux capability the app doesn't need |
| No privilege escalation | `allowPrivilegeEscalation: false` | blocks setuid/`sudo`-style escalation |
| Seccomp | `seccompProfile: RuntimeDefault` | restricts the syscall surface to the runtime default |
| SA token | `automountServiceAccountToken: false` | the app needs no Kubernetes API access, so don't hand it a token |

### 2. Network security

- **Private worker nodes on both clouds:** nodes have no public IP. On AWS they sit in private
  subnets with egress via a NAT gateway; on GKE `enable_private_nodes = true` with egress via
  Cloud NAT. Inbound traffic reaches pods only through a load balancer.
- **Public, IAM-authenticated API endpoints (deliberate):** control-plane endpoints stay public
  so operators and CI need no VPN/bastion. Access is still gated by cloud IAM + TLS. Locking the
  endpoint down (authorized networks / fully private) is a documented next step.
- **Dedicated VPCs:** never the default VPC on either cloud; explicit CIDR plans.
- **Single ingress point:** a cloud load balancer per Service, not node-port exposure.
- **VPC-native + Workload Identity (GCP):** alias-IP networking and keyless pod identity.

### 3. Identity & credentials

- **No long-lived credentials in state.** The Helm/Kubernetes provider authenticates with a
  **short-lived token minted at apply time** — `aws eks get-token` (exec plugin) on AWS, and a
  `google_client_config` access token on GCP. Nothing durable is written to the state file.
- **IRSA / Workload Identity ready:** the chart exposes `serviceAccount.annotations` so the
  workload can be granted scoped cloud IAM later without code changes.
- **Cluster-creator admin via EKS access entries** (not the legacy `aws-auth` ConfigMap).

### 4. State security (see `terraform/bootstrap`)

The remote-state bucket holds the most sensitive artifact in the system, so the bootstrap
hardens it explicitly:

| Control | AWS S3 | GCP GCS |
|---|---|---|
| Encryption at rest | SSE-S3 (AES256) + bucket keys | Google-managed default |
| Versioning (recovery) | enabled | enabled |
| Public access | all four public-access blocks on | `public_access_prevention = enforced` + UBLA |
| Transport security | bucket policy **denies non-TLS** | TLS always |
| Locking | S3 native lock-file (1.10+) | GCS built-in |
| Accidental-deletion guard | `prevent_destroy` | `prevent_destroy` + `force_destroy = false` |
| Cost/retention | expire noncurrent versions @ 90d | keep newest 10 versions |

### 5. Supply chain & rollout safety

- **Pin the image:** defaults to `latest` for convenience but the docs and chart comments call
  out pinning to an immutable tag/digest in production (reproducibility + real rollbacks).
- **Atomic releases:** `helm_release` runs with `atomic = true` + `cleanup_on_fail = true`, so a
  failed rollout automatically rolls back instead of leaving a half-applied release.
- **Pinned providers + committed lock files** prevent surprise provider upgrades.

---

## Design decisions & rationale

**Why a Helm chart installed by Terraform (not raw `kubernetes_*` resources).** Packaging is
explicitly part of the product. A versioned chart is distributable (push to an OCI/Helm
registry), independently versionable, and a customer can `helm install` it without Terraform.
Its `values.yaml` doubles as the workload's public contract. Terraform then installs it via
`helm_release`, so the same artifact serves both "we run it" and "you run it" delivery models.

**Why three layers with create-or-BYO toggles.** The assignment calls out that customers may
already own a VPC and/or a cluster. Modeling network, cluster, and workload as separate modules
— each able to *create* or *look up* its resources and emitting identical outputs either way —
means one composition serves every customer situation without code branches.

**Why separate states (and a region directory level).** A team that owns a cluster and a team
that ships a workload move on different cadences and shouldn't share a state file or blast
radius. The `examples/*-byo` roots keep the workload in its own state, reading the cluster by
lookup. The `<cloud>/<region>/<env>` directory + state-key scheme makes a second region a copy
of a directory, not a refactor.

**Why short-lived token auth.** Storing kubeconfig tokens or cloud keys in Terraform state is a
common and serious leak. Exec-plugin / metadata tokens are minted per run and never persisted.

**Why no CPU limit on the container.** Requests + HPA govern scheduling and scale-out; a hard
CPU limit mostly causes CFS throttling and latency under load. Memory *is* limited (OOM is the
real failure mode to bound).

**Why `maxUnavailable: 0`.** Zero-downtime deploys: capacity never dips below desired during a
rollout; new pods must pass readiness before old pods are removed. Paired with a
`PodDisruptionBudget` so voluntary disruptions (node drains/upgrades) also preserve capacity.

**Why a cloud load balancer per Service instead of an ingress controller.** Each Service is
exposed through a native cloud load balancer rather than an in-cluster ingress controller, and
that was a deliberate choice given the current state of the ingress ecosystem:

- **`ingress-nginx`** — long the de-facto default — has had its **long-term future called into
  question** (the project has signalled it is winding down), so building a customer-facing
  product on it today risks adopting a dependency on an uncertain path.
- **Traefik** is a capable alternative but is still relatively new in this context; I'd want
  more production soak time before standardizing a shipped product on it.
- **Istio** (and full service meshes generally) bring L7 routing, mTLS, and traffic policy, but
  are far more operational surface area than a single workload justifies.

A `LoadBalancer` Service is boring in the best way: zero extra components to operate, portable
across AWS and GCP, and provisioned by the cloud's own controller. **If a service mesh became
desirable** — many services behind one entry point, mTLS between services, fine-grained traffic
shifting — it would absolutely be reconsidered, and the chart's Service abstraction keeps that
swap (to an Ingress or a mesh gateway) a localized change rather than a rewrite.

---

## Setup instructions

### Prerequisites

- **Terraform** `~> 1.10` (tested on 1.15) and **Helm 3**.
- **AWS:** credentials configured (`aws configure` / SSO) with rights to create VPC/EKS/S3.
- **GCP:** `gcloud auth application-default login`, a project, and rights to create VPC/GKE/GCS.

### Step 0 — Bootstrap the remote-state bucket (once per cloud)

This creates the hardened, versioned `e2b-challenge-terraform-state` bucket that every backend
points at. It uses **local state** by design (it's creating the bucket remote state would live
in). Details in [terraform/bootstrap/README.md](terraform/bootstrap/README.md).

```bash
# AWS
cd terraform/bootstrap/aws
terraform init
terraform apply -var region=us-east-1

# GCP
cd terraform/bootstrap/gcp
terraform init
terraform apply -var project_id=<your-project> -var location=US
```

### Step 1 — Deploy an environment (create everything)

```bash
# AWS
cd terraform/environments/aws/us-east-1/dev
cp terraform.tfvars.example terraform.tfvars      # adjust values if needed
terraform init                                     # backend bucket is preset
terraform apply -target=module.eks                 # see "first-apply ordering" below
terraform apply
```

```bash
# GCP
cd terraform/environments/gcp/us-central1/dev
cp terraform.tfvars.example terraform.tfvars      # set project_id
terraform init
terraform apply -target=module.gke
terraform apply
```

### Step 2 — Verify

```bash
$(terraform output -raw kubeconfig_command)        # configure kubectl for this cluster
kubectl -n e2b rollout status deploy/sre-workload
kubectl -n e2b get pods,hpa,pdb
kubectl -n e2b port-forward svc/sre-workload 8080:80 &
curl -fsS localhost:8080/                          # → ok
```

### Deploying into a customer's existing cluster (BYO)

```bash
cd terraform/examples/aws-byo      # or terraform/examples/gcp-byo
terraform init
terraform apply -var cluster_name=<existing-cluster> -var region=<region>
```

Or drive the full composition with toggles, e.g. `terraform apply -var create_vpc=false
-var existing_vpc_id=vpc-… ` — each environment's `terraform.tfvars.example` documents the
BYO-VPC and BYO-cluster blocks.

---

## First-apply ordering (read before applying)

Each full-stack composition configures the Helm provider from the cluster module's outputs in
the *same* configuration. On a clean apply the cluster doesn't exist yet, and Terraform can't
configure a provider from values that don't exist — so create the cluster first, then the rest:

```bash
terraform apply -target=module.eks    # (or module.gke)
terraform apply
```

Subsequent applies need no targeting. The `examples/*-byo` roots avoid this entirely by keeping
the workload in a state separate from the cluster — the cleaner production pattern, and the
reason both styles are included. Full rationale in
[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md#known-tradeoff-provider-config-from-same-apply-outputs).

---

## CI/CD & testing

Two GitHub Actions workflows ([`.github/workflows/`](.github/workflows)), detailed in
[docs/CICD.md](docs/CICD.md):

- **`ci.yml`** (every PR / push) — `fmt`, `validate` (all 6 roots), `tflint`, `terraform test`,
  `helm lint` + `kubeconform` + `helm unittest`, and a `trivy` IaC scan. No cloud credentials
  needed — all static analysis or mocked-provider tests.
- **`deploy.yml`** (manual) — keyless **OIDC** auth, `plan` → **environment-gated** `apply` of
  the exact reviewed plan artifact.

Tests are weighted to fast, free, deterministic checks (no real infra in CI):

- **`terraform test`** with `mock_provider` — verifies the workload module's wiring and the
  **bring-your-own invariant** (`create_vpc/create_network = false` passes existing IDs through).
- **`helm unittest`** — asserts probes hit `:9090`, the hardened securityContext, `maxUnavailable: 0`,
  HPA bounds, the PDB, and the `ClusterIP` default.

Run everything locally:

```bash
terraform fmt -recursive -check
terraform -chdir=terraform/modules/workload init -backend=false && terraform -chdir=terraform/modules/workload test
helm lint helm/sre-workload
helm plugin install https://github.com/helm-unittest/helm-unittest   # once
helm unittest helm/sre-workload
```

Day-2 operations — deploy, upgrade, **roll back**, scale, observe, troubleshoot, tear down —
are in [docs/OPERATIONS.md](docs/OPERATIONS.md). The chart values reference is in
[helm/sre-workload/README.md](helm/sre-workload/README.md).

---

## Known gaps & next steps

Called out deliberately — these are conscious scope choices, not oversights:

- **Public control-plane endpoints (by design).** Worker nodes are private on both clouds, but
  the API endpoints are intentionally public (IAM + TLS authenticated) so operators and CI need
  no VPN/bastion. Hardening further — `master_authorized_networks` to allow-list source IPs, or
  a fully private endpoint with VPN/bastion — is a deliberate next step, not an oversight.
- **No `NetworkPolicy` yet.** A default-deny + explicit-allow policy would lock down pod-to-pod
  traffic; out of scope for a single workload but the natural next layer. (The decision to skip
  an ingress controller / service mesh is covered above under
  [Design decisions](#design-decisions--rationale), not a gap.)
- **Single-stage state in the full-stack envs.** The `*-byo` examples show the cleaner
  split-state pattern; I'd graduate the full-stack envs to the same split for production.
- **Real-cloud integration tests not wired.** CI runs unit/mock tests only; a scheduled job
  that applies to an ephemeral cluster and asserts the workload serves traffic (Terratest or
  `terraform test` with real providers) would be the next rung up the test pyramid.
```
