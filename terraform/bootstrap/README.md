# Bootstrap — Terraform remote state buckets

Creates the remote-state buckets that every other configuration in this repo uses for its
backend. **Run this once per cloud, before anything else.**

These configs use **local state by design**: they create the very bucket that remote state
would live in, so they can't use a remote backend themselves (chicken-and-egg). They are
low-churn (a state bucket rarely changes), and the buckets are protected with
`prevent_destroy`.

Both buckets are created hardened:

| Control | AWS (S3) | GCP (GCS) |
|---------|----------|-----------|
| Versioning | enabled | enabled |
| Encryption at rest | SSE-S3 (AES256) | Google-managed (default) |
| Public access | fully blocked | `public_access_prevention = enforced` |
| Access model | — | uniform bucket-level access |
| TLS enforced | bucket policy denies non-TLS | always TLS |
| Old-version cleanup | noncurrent expire after 90d | keep newest 10 versions |
| Deletion guard | `prevent_destroy` | `prevent_destroy` + `force_destroy = false` |

The default bucket name is `e2b-challenge-terraform-state` on both clouds — matching the
`backend` blocks in `environments/` and `examples/`. Bucket names are **globally unique**;
if the name is taken, override `-var state_bucket_name=...` here and in the backends.

## AWS

```bash
cd terraform/bootstrap/aws
terraform init
terraform apply -var region=us-east-1
```

## GCP

```bash
cd terraform/bootstrap/gcp
terraform init
terraform apply -var project_id=<your-project> -var location=US
```

## After bootstrap

The backends are already wired to `e2b-challenge-terraform-state`, so you can go straight to
an environment:

```bash
cd ../../environments/aws/us-east-1/dev   # or gcp/us-central1/dev
terraform init                            # initializes the S3/GCS backend
```

> Optional: to also store the bootstrap's *own* state remotely, add a matching `backend`
> block after the bucket exists and run `terraform init -migrate-state`.
