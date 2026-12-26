# Criteria for secure-cicd-pipeline

Each criterion states how it is verified (test, policy or scan).

Status values:

- **Verified:** a command in this repository proves it, and the result is recorded in [evidence.md](evidence.md).
- **Reviewed:** the artifact is in the repository and was checked by reading it.
- **Pending:** needs a setting that is not enabled yet, such as a registry.

The workflow has not run on GitHub yet. Criteria marked Verified were checked by running the same commands locally.

| ID | Requirement | Verification | Status |
|---|---|---|---|
| CP-01 | No secret is committed, in any commit | `secrets` job: `gitleaks git` over the full history | Verified |
| CP-02 | Every policy has tests that pass | `policy` job: `conftest verify --policy policies` (25 tests) | Verified |
| CP-03 | An insecure Kubernetes manifest is rejected | `scripts/check-gate.sh` runs the `kubernetes` policies on `examples/app/bad/manifests` and fails if they are accepted | Verified |
| CP-04 | An insecure Dockerfile is rejected | `scripts/check-gate.sh` runs the `dockerfile` policies on `examples/app/bad/Dockerfile` | Verified |
| CP-05 | Insecure Terraform is rejected | `scripts/check-gate.sh` runs the `terraform` policies on `examples/iac/bad/main.tf` | Verified |
| CP-06 | The compliant examples pass the policies and the linter | `policy` job on `good/`; `manifests` job runs kubeconform (`-strict`, Kubernetes schemas) and kube-linter on `examples/app/good/manifests` | Verified |
| CP-07 | The image has no fixable CRITICAL vulnerability | `image` job: Trivy with `severity: CRITICAL`, `ignore-unfixed: true`, `exit-code: 1` | Verified |
| CP-08 | Each build produces an SBOM | `image` job: Syft writes `sbom.spdx.json`, uploaded as the `sbom` artifact | Reviewed |
| CP-09 | An image is not built unless all gates pass | `image` declares `needs: [secrets, docs, manifests, policy]` | Reviewed |
| CP-10 | Workloads use images only from the approved registry | `approved_registries` in `policies/kubernetes/image_policy.rego`, with a test for a rejected registry | Verified |
| CP-11 | Jobs run with least privilege | `permissions: contents: read` at workflow level. Only `publish` adds `packages: write` and `id-token: write` | Reviewed |
| CP-12 | A published image is signed | `publish` job: cosign keyless signing by digest. Check with the command in [publishing.md](publishing.md) | Pending |

## How to check CP-02 to CP-06 locally

```bash
conftest verify --policy policies
scripts/check-gate.sh
conftest test examples/app/good/manifests --policy policies/kubernetes --namespace kubernetes
conftest test examples/app/good/Dockerfile --policy policies/dockerfile --namespace dockerfile
conftest test examples/iac/good/main.tf --parser hcl2 --policy policies/terraform --namespace terraform
```
