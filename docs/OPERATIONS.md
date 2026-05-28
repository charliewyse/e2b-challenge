# Operations Runbook

Day-2 operations for the sre-workload deployment. Commands assume the `e2b` namespace
and release name `sre-workload`; adjust if you overrode them.

## Conventions

```bash
NS=e2b
REL=sre-workload
```

Point `kubectl` at the cluster (from the environment outputs):

```bash
# AWS
aws eks update-kubeconfig --name <cluster> --region <region>
# GCP
gcloud container clusters get-credentials <cluster> --region <region> --project <project>
```

## Deploy / update

Deployments flow through Terraform (infra + release) or Helm (release only).

```bash
# Full stack (infra + workload)
cd terraform/environments/aws/us-east-1/dev   # or gcp/us-central1/dev
terraform plan -out=tfplan
terraform apply tfplan

# Workload only, existing cluster
cd terraform/examples/aws-byo
terraform apply -var cluster_name=<cluster> -var app_image_tag=<tag>
```

Ship a new image version by changing `app_image_tag` (Terraform) or
`--set image.tag=` (Helm) and re-applying. **Pin to an immutable tag or digest in
production** — `latest` defeats rollback and reproducibility.

## Verify a rollout

```bash
kubectl -n $NS rollout status deploy/$REL --timeout=120s
kubectl -n $NS get pods -l app.kubernetes.io/name=$REL -o wide
kubectl -n $NS get hpa,pdb
helm -n $NS status $REL
```

A healthy rollout: all pods `Running`/`Ready`, HPA shows current/target metrics, no
restarts. Because `maxUnavailable: 0`, capacity never dips below desired during the roll.

## Roll back

```bash
# Helm (fast, release-level)
helm -n $NS history $REL
helm -n $NS rollback $REL <REVISION> --wait

# Terraform-managed: revert app_image_tag to the previous value and re-apply.
```

`helm_release` uses `atomic = true`, so a **failed** apply auto-rolls-back. Use manual
rollback to revert a *successful but bad* release.

## Scale

```bash
# Autoscaling is on by default. Adjust bounds:
helm -n $NS upgrade $REL helm/sre-workload --reuse-values \
  --set autoscaling.minReplicas=5 --set autoscaling.maxReplicas=20

# Or via Terraform: edit the workload module's `autoscaling` block and apply.

# Inspect autoscaling decisions:
kubectl -n $NS describe hpa $REL
```

Node capacity scales via cluster autoscaling (EKS managed node group / GKE node pool
autoscaler) within the min/max set in the cluster module.

## Observe / health-check

```bash
kubectl -n $NS port-forward svc/$REL 8080:80 &
curl -fsS localhost:8080/                 # app (returns "ok")

# Probe the internal health port from inside a pod:
POD=$(kubectl -n $NS get pod -l app.kubernetes.io/name=$REL -o name | head -1)
kubectl -n $NS exec $POD -- wget -qO- localhost:9090/health
kubectl -n $NS logs -l app.kubernetes.io/name=$REL --tail=50
```

## Troubleshooting

| Symptom | Likely cause | Action |
|---------|-------------|--------|
| Pods stuck `0/1 Running` | readiness `/ready` still 503 | check logs; raise `probes.startup.failureThreshold` if cold start is slow |
| `CrashLoopBackOff` | liveness killing before ready | confirm startupProbe present; check resource limits |
| Rollout never completes | `progressDeadlineSeconds` exceeded | `kubectl rollout status`; inspect events; `helm rollback` |
| HPA `<unknown>` targets | metrics-server missing | install metrics-server (EKS add-on / GKE has it by default) |
| `Pending` pods | no node capacity | check cluster autoscaler / node-pool max; node events |
| Provider auth error on apply | expired/wrong cloud creds | re-auth (`aws`/`gcloud`); confirm RBAC/access entry |

## Tear down

```bash
# Full stack — destroys workload, then cluster, then network
cd terraform/environments/aws/us-east-1/dev   # or gcp/us-central1/dev
terraform destroy

# Workload only
cd terraform/examples/aws-byo
terraform destroy
```

`LoadBalancer` Services provision cloud load balancers. Always tear down via
`terraform destroy` (which removes the Helm release and its Services) rather than deleting
LBs by hand, to avoid orphaned cloud resources. If a destroy hangs on a stuck release,
`helm -n $NS uninstall $REL` then re-run destroy.
