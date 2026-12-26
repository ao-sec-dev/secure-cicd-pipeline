# Evidence

Local runs of the same commands the pipeline uses. The workflow had not run on GitHub when this was recorded. Tool versions: Conftest 0.71.1, kube-linter 0.8.3, kubeconform 0.8.0, Trivy 0.77.0, gitleaks 8.30.1.

## Policy unit tests (CP-02)

```
$ conftest verify --policy policies --no-color
25 tests, 25 passed, 0 warnings, 0 failures, 0 exceptions, 0 skipped
```

## Compliant examples pass (CP-06)

```
$ conftest test --no-color examples/app/good/manifests --policy policies/kubernetes --namespace kubernetes
24 tests, 24 passed, 0 warnings, 0 failures, 0 exceptions
$ conftest test --no-color examples/app/good/Dockerfile --policy policies/dockerfile --namespace dockerfile
4 tests, 4 passed, 0 warnings, 0 failures, 0 exceptions
$ conftest test --no-color examples/iac/good/main.tf --parser hcl2 --policy policies/terraform --namespace terraform
3 tests, 3 passed, 0 warnings, 0 failures, 0 exceptions
$ kube-linter lint --do-not-auto-add-defaults --include <checks> examples/app/good/manifests
KubeLinter 0.8.3
No lint errors found!
$ kubeconform -strict -summary examples/app/good/manifests
Summary: 3 resources found in 1 file - Valid: 3, Invalid: 0, Errors: 0, Skipped: 0
```

## Insecure examples are rejected (CP-03, CP-04, CP-05, CP-10)

```
$ scripts/check-gate.sh
OK: bad Kubernetes manifest was rejected
    FAIL - examples/app/bad/manifests/app.yaml - kubernetes - container "app" must not be privileged
    FAIL - examples/app/bad/manifests/app.yaml - kubernetes - container "app" must not use the latest tag
    FAIL - examples/app/bad/manifests/app.yaml - kubernetes - container "app" must set a CPU limit
    FAIL - examples/app/bad/manifests/app.yaml - kubernetes - container "app" must set a memory limit
    FAIL - examples/app/bad/manifests/app.yaml - kubernetes - container "app" must set allowPrivilegeEscalation to false
    FAIL - examples/app/bad/manifests/app.yaml - kubernetes - container "app" must set runAsNonRoot to true
    FAIL - examples/app/bad/manifests/app.yaml - kubernetes - container "app" uses image "docker.io/library/nginx:latest" from a registry that is not approved
    
    8 tests, 1 passed, 0 warnings, 7 failures, 0 exceptions
OK: bad Dockerfile was rejected
    FAIL - examples/app/bad/Dockerfile - dockerfile - Dockerfile must set a non-root USER
    FAIL - examples/app/bad/Dockerfile - dockerfile - base image must not use the latest tag
    
    4 tests, 2 passed, 0 warnings, 2 failures, 0 exceptions
OK: bad Terraform was rejected
    FAIL - examples/iac/bad/main.tf - terraform - aws_s3_bucket.public needs an aws_s3_bucket_server_side_encryption_configuration named "public"
    FAIL - examples/iac/bad/main.tf - terraform - aws_s3_bucket_public_access_block.public must set block_public_acls to true
    FAIL - examples/iac/bad/main.tf - terraform - aws_s3_bucket_public_access_block.public must set block_public_policy to true
    FAIL - examples/iac/bad/main.tf - terraform - aws_s3_bucket_public_access_block.public must set ignore_public_acls to true
    FAIL - examples/iac/bad/main.tf - terraform - aws_s3_bucket_public_access_block.public must set restrict_public_buckets to true
    
    5 tests, 0 passed, 0 warnings, 5 failures, 0 exceptions
The gate blocked every bad example.
```

## Image scan (CP-07)

The image built from `examples/app/good` was started locally, and the HTTP server answered on port 8080. Trivy was run on the exported image with the same flags as the pipeline (`--severity CRITICAL --ignore-unfixed --exit-code 1`). It exited with code 0 and reported no vulnerabilities and no secrets.
