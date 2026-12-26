# 0003. Publish and sign images only when a registry is enabled

Status: accepted

## Context

The pipeline builds and scans an example image. Publishing and signing it needs a registry and permissions that depend on the owner's account. The repository must stay usable by anyone who clones it, without a registry.

## Options considered

1. **Always push.** Fails for forks and for an owner who has not set up a registry.
2. **Never push.** The supply-chain half of the story (signed image, SBOM) stays missing.
3. **Push only when a repository variable enables it.** The default run builds, scans and produces the SBOM. Publishing is one setting away.

## Decision

Option 3. The `publish` job runs only on a push to `main` when the repository variable `PUBLISH_IMAGE` is `true`. It pushes to GitHub Container Registry (`ghcr.io/ao-sec-dev/secure-cicd-example-app`), then signs the image by digest with cosign keyless signing, which uses the workflow's OIDC identity and no stored key.

The `publish` job is the only job with `packages: write` and `id-token: write`. All other jobs have read-only `contents` access.

## Consequences

- Without the variable, `publish` is skipped and the rest of the pipeline is unchanged.
- The Kubernetes policy approves only images under `ghcr.io/ao-sec-dev/`. Using another registry means changing `approved_registries` in `policies/kubernetes/image_policy.rego` and `IMAGE_REPOSITORY` in the workflow. The steps are in [../publishing.md](../publishing.md).
- `publish` rebuilds the image from the same commit, so its digest can differ from the one Trivy scanned in the `image` job. Pinning the base image by digest would remove this gap and is left as a later improvement.
