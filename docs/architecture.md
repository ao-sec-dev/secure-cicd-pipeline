# Architecture of secure-cicd-pipeline

![Pipeline architecture](images/pipeline-architecture.svg)

## Components

| Component | Where | Role |
|---|---|---|
| Workflow | `.github/workflows/ci.yml` | Runs the jobs on every pull request and every push to `main` |
| Policies | `policies/kubernetes`, `policies/dockerfile`, `policies/terraform` | Rego rules run by Conftest. Each directory has a `_test.rego` file |
| Good examples | `examples/app/good`, `examples/iac/good` | Compliant inputs. They must pass every check |
| Bad examples | `examples/app/bad`, `examples/iac/bad` | Insecure inputs. They must be rejected |
| Gate check | `scripts/check-gate.sh` | Fails if any bad example is accepted |

## Jobs and order

1. `secrets`, `docs`, `manifests` and `policy` run in parallel. They need nothing from each other.
2. `image` starts only when all four pass. It builds `examples/app/good`, scans it with Trivy and writes an SBOM.
3. `publish` starts after `image`. It runs only on `main` when the repository variable `PUBLISH_IMAGE` is `true`. See [publishing.md](publishing.md).

The gate is the dependency between step 1 and step 2: an insecure change stops before an image is built.

## Policies

| Package | Input | Rules |
|---|---|---|
| `kubernetes` | Deployment, StatefulSet, DaemonSet | No privileged container. `runAsNonRoot` set. `allowPrivilegeEscalation` false. CPU and memory limits set. Image from an approved registry and pinned by a tag other than `latest`, or by a digest |
| `dockerfile` | Dockerfile | A non-root `USER` is set and the last `USER` is not root. Base image pinned by a tag other than `latest`, or by a digest |
| `terraform` | `aws_s3_bucket` | A public access block with all four settings true and a server-side encryption configuration, both with the same resource name as the bucket |

Kubernetes admission-time enforcement is out of scope here. It lives in `k8s-policy-as-code` as Kyverno policies. See [decision 0001](decisions/0001-use-conftest-for-ci-policy-checks.md).

## Trust boundaries

- Every job has `contents: read` only. `publish` adds `packages: write` and `id-token: write`, and nothing else has them.
- No long-lived credential is stored. The registry login uses the run's `GITHUB_TOKEN`, and signing uses the run's OIDC identity.
- Pull requests from forks do not get the `publish` job, because it runs only on a push to `main`.
- Tools are downloaded from their official release pages at pinned versions. GitHub Actions are pinned by tag, not by commit SHA.

## Limits

- The manifests are validated against the Kubernetes schemas but never applied to a cluster. `team-a` is not created by the example, and the pod has not been started under its security context.
- The example workload is a static HTTP server, chosen to keep the image small. It shows the gate, not an application.
- Trivy is configured to fail only on fixable CRITICAL findings. Lower severities appear in no report.
- The `publish` job rebuilds the image, so its digest can differ from the scanned one. See [decision 0003](decisions/0003-publish-images-only-when-a-registry-is-enabled.md).
