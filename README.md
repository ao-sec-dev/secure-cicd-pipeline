# secure-cicd-pipeline

[![CI](https://github.com/ao-sec-dev/secure-cicd-pipeline/actions/workflows/ci.yml/badge.svg)](https://github.com/ao-sec-dev/secure-cicd-pipeline/actions/workflows/ci.yml)

A GitHub Actions pipeline with security gates. It scans for secrets, checks Kubernetes manifests, Dockerfiles and Terraform against tested policies, and builds, scans and inventories a container image. A change that breaks a rule stops the run before an image is built. The repository includes a compliant example and an insecure one for each input type, and a script that fails if the insecure ones are ever accepted.

## Problem

Security checks that run only at review time, or only on the happy path, give a false sense of safety:

- insecure manifests and Dockerfiles reach the cluster because nothing checks them before merge;
- a pipeline that has only seen compliant input may not block anything, and nobody notices;
- policies written without tests drift or silently stop matching;
- images ship without a vulnerability scan or a record of what is inside them.

This repository shows one pipeline that blocks these cases, with the evidence that the gates work.

## Architecture

![Pipeline architecture of secure-cicd-pipeline](docs/images/pipeline-architecture.svg)

English alt text: A commit triggers four parallel gates: a gitleaks secret scan, YAML and link checks, kubeconform and kube-linter on the good manifests, and the policy job that runs the policy unit tests, checks that the good examples pass and checks that the bad examples are rejected. When all four pass, the image job builds the example image, scans it with Trivy and writes an SPDX SBOM. An optional publish job, enabled by a repository variable, pushes the image to ghcr.io and signs it with cosign.

Texto alternativo (español): Un commit dispara cuatro compuertas en paralelo: escaneo de secretos con gitleaks, validación de YAML y enlaces, kubeconform y kube-linter sobre los manifiestos correctos, y el job de políticas, que ejecuta las pruebas unitarias, comprueba que los ejemplos correctos pasan y que los incorrectos son rechazados. Cuando las cuatro pasan, el job de imagen construye la imagen de ejemplo, la escanea con Trivy y genera un SBOM SPDX. Un job de publicación opcional, activado con una variable del repositorio, sube la imagen a ghcr.io y la firma con cosign.

Components, job order, policies and trust boundaries: [docs/architecture.md](docs/architecture.md).

## Key decisions

- [0001](docs/decisions/0001-use-conftest-for-ci-policy-checks.md): run policies with Conftest (Rego) instead of the Kyverno CLI or custom scripts.
- [0002](docs/decisions/0002-prove-the-gate-with-good-and-bad-examples.md): prove the gate with a good and a bad example for each input type, plus unit tests for every policy.
- [0003](docs/decisions/0003-publish-images-only-when-a-registry-is-enabled.md): publish and sign the image only when a repository variable enables it.

## Security criteria

Twelve criteria (`CP-01` to `CP-12`), each with a verification method and a status. See [docs/criteria.md](docs/criteria.md) and the recorded local runs in [docs/evidence.md](docs/evidence.md).

| Area | Control | Verified by |
|---|---|---|
| Secrets | No secret in any commit | gitleaks over the full history |
| Policy | Insecure Kubernetes, Dockerfile and Terraform input is rejected | `scripts/check-gate.sh` |
| Policy quality | Every policy has passing and failing tests | `conftest verify` |
| Image | No fixable CRITICAL vulnerability, SBOM per build | Trivy, Syft |
| Supply chain | Approved registry only, signed image when published | `image_policy.rego`, cosign |

## How to run it

Prerequisites: [Conftest](https://www.conftest.dev/), [kubeconform](https://github.com/yannh/kubeconform), [kube-linter](https://github.com/stackrox/kube-linter), and optionally Docker and [Trivy](https://trivy.dev/) for the image. On macOS: `brew install conftest kube-linter kubeconform trivy`.

```bash
# Unit tests for the policies
conftest verify --policy policies

# The compliant examples must pass
conftest test examples/app/good/manifests --policy policies/kubernetes --namespace kubernetes
conftest test examples/app/good/Dockerfile --policy policies/dockerfile --namespace dockerfile
conftest test examples/iac/good/main.tf --parser hcl2 --policy policies/terraform --namespace terraform

# The insecure examples must be rejected (the script fails if any is accepted)
scripts/check-gate.sh

# Optional: build and scan the image
docker build -t ghcr.io/ao-sec-dev/secure-cicd-example-app:local examples/app/good
trivy image --severity CRITICAL --ignore-unfixed --exit-code 1 ghcr.io/ao-sec-dev/secure-cicd-example-app:local
```

To see the gate fail on your own change, add `privileged: true` to `examples/app/good/manifests/app.yaml` and run the Kubernetes check again.

### Publish and sign the image

Publishing is off by default. See [docs/publishing.md](docs/publishing.md).

## Repository layout

```
.github/workflows/ci.yml   The pipeline
policies/                  Rego policies and their tests, one directory per input type
examples/app/good|bad      Dockerfile and Kubernetes manifests
examples/iac/good|bad      Terraform
scripts/check-gate.sh      Fails if a bad example is accepted
docs/                      Architecture, criteria, decisions, evidence, publishing
```

## License

[MIT](LICENSE)
