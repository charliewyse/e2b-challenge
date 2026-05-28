# CI/CD & Testing

Two GitHub Actions workflows under [`.github/workflows/`](../.github/workflows):

| Workflow | Trigger | Needs cloud creds? | Purpose |
|----------|---------|--------------------|---------|
| `ci.yml` | every PR + push to `main` | **No** | validate, lint, scan, test |
| `deploy.yml` | manual (`workflow_dispatch`) | Yes (OIDC) | plan → gated apply |

## CI (`ci.yml`)

Everything in CI is static analysis or runs against **mocked providers**, so it needs no
credentials and is safe on untrusted PRs. Jobs run in parallel:

| Job | What it does |
|-----|--------------|
| `fmt` | `terraform fmt -check -recursive` |
| `validate` | `terraform validate` on all 6 roots (matrix, `-backend=false`) |
| `tflint` | best-practice linting across all modules/roots |
| `terraform-test` | `terraform test` on the `workload`, `aws/network`, `gcp/network` modules |
| `helm` | `helm lint`, `kubeconform` schema validation, `helm unittest` |
| `security` | `trivy` IaC misconfiguration scan (report-only by default) |

## Testing strategy

The pyramid here is deliberately weighted to **fast, free, deterministic** tests — no real
infrastructure is created in CI.

### Terraform unit tests (`terraform test` + `mock_provider`)

Located in each module's `tests/*.tftest.hcl`. They use the native test framework (1.6+) with
mocked providers (1.7+), so they exercise real module logic with zero cloud cost:

- **`modules/workload`** — defaults wire through to the `helm_release` (namespace, atomic,
  create_namespace), the chart path resolves to the bundled chart, `app_version` reflects the
  image tag, and an invalid `service_type` is rejected by variable validation.
- **`modules/aws/network`** & **`modules/gcp/network`** — the **bring-your-own invariant**:
  with `create_vpc/create_network = false` the module creates nothing and passes the supplied
  VPC/subnet/range IDs straight through its outputs.

Run locally:

```bash
terraform -chdir=terraform/modules/workload init -backend=false
terraform -chdir=terraform/modules/workload test
```

### Helm chart tests (`helm unittest`)

Located in `helm/sre-workload/tests/*_test.yaml` — they assert the rendered manifests so the
workload's guarantees can't silently regress:

- all three probes target the internal port (`startup`/`readiness` → `/ready`, `liveness` → `/health`);
- the container is hardened (`readOnlyRootFilesystem`, `runAsNonRoot`, `allowPrivilegeEscalation: false`, drop `ALL`, seccomp `RuntimeDefault`);
- rollout is zero-downtime (`maxUnavailable: 0`);
- the HPA renders with the right bounds when enabled and is absent when disabled;
- the PDB renders by default; the Service defaults to `ClusterIP`.

Run locally:

```bash
helm plugin install https://github.com/helm-unittest/helm-unittest   # once
helm unittest helm/sre-workload
```

### Schema & security

- **kubeconform** validates rendered manifests against the Kubernetes OpenAPI schemas.
- **trivy** scans the Terraform for misconfigurations. It is **report-only** to start (so the
  pipeline isn't blocked by opinionated defaults); flip `exit-code: "1"` in `ci.yml` to enforce.

## CD (`deploy.yml`)

Manually dispatched against one environment root. It separates **plan** from **apply** and
applies the *exact reviewed plan artifact* — the apply job never re-plans.

```
workflow_dispatch(root)
   └─ plan   → terraform plan -out=tfplan → upload artifact
   └─ apply  → [environment: production → required reviewers] → terraform apply tfplan
```

### Keyless authentication (OIDC)

No static cloud keys are stored. The workflow assumes a cloud identity at run time via GitHub
OIDC. Configure once:

| Cloud | Configure |
|-------|-----------|
| AWS | repo secret `AWS_ROLE_ARN` (IAM role with a trust policy for this repo's OIDC subject); repo var `AWS_REGION` |
| GCP | repo secrets `GCP_WIF_PROVIDER` (Workload Identity provider resource) and `GCP_SERVICE_ACCOUNT` |

Then create a GitHub **Environment** named `production` with **required reviewers** — that is
what gates the apply behind human approval.

### First-apply ordering

Initial cluster bring-up still needs the documented `-target=module.eks|gke` first apply
(see the README). `deploy.yml` is intended for ongoing changes to an environment whose cluster
already exists, or for the workload-only `examples/*-byo` roots (which have no ordering caveat).
