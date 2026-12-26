# Publishing and signing the example image

By default the pipeline builds, scans and produces an SBOM, and it does not push anything. This page lists the steps to enable publishing. See [decision 0003](decisions/0003-publish-images-only-when-a-registry-is-enabled.md).

## Enable publishing to GitHub Container Registry

1. In the repository, go to **Settings > Secrets and variables > Actions > Variables** and create the variable `PUBLISH_IMAGE` with the value `true`.
2. Check that **Settings > Actions > General > Workflow permissions** allows the workflow to request `packages: write`. The `publish` job declares the permission itself, and an organization policy can still restrict it.
3. Push to `main`. The `publish` job pushes `ghcr.io/ao-sec-dev/secure-cicd-example-app:<commit sha>` and signs it.

The package is private by default. Set its visibility to public in the package settings if the repository is public and you want others to verify it.

## Verify the signature

```bash
cosign verify \
  --certificate-identity-regexp '^https://github.com/ao-sec-dev/secure-cicd-pipeline/\.github/workflows/ci\.yml@' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  ghcr.io/ao-sec-dev/secure-cicd-example-app@sha256:<digest>
```

## Use a different registry

1. Change `approved_registries` in `policies/kubernetes/image_policy.rego`, and update the matching test in `policies/kubernetes/workload_test.rego`.
2. Change `IMAGE_REPOSITORY` in `.github/workflows/ci.yml` and the `image:` value in `examples/app/good/manifests/app.yaml`.
3. Replace the `docker/login-action` step in the `publish` job with the login for that registry.
4. Run `conftest verify --policy policies` before pushing.
