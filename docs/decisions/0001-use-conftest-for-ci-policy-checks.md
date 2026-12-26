# 0001. Use Conftest for policy checks in CI

Status: accepted

## Context

The pipeline must reject manifests and infrastructure code that break the platform's rules before anything is deployed. The rules are written as policies, and the same checks should run on a developer's machine and in CI.

## Options considered

1. **Kyverno CLI.** Uses the same policy language as the admission controller in `k8s-policy-as-code`. Fewer tools to learn, but it targets Kubernetes resources only.
2. **Conftest.** Runs Rego policies against structured files: Kubernetes manifests, Terraform plans, Dockerfiles and other configuration. Apache-2.0, part of the Open Policy Agent project.
3. **Custom scripts.** Quick to start, but hard to test and review.

## Decision

Use Conftest for policy checks in the pipeline. Policies live in `policies/` in this repository, and each policy has unit tests run with `conftest verify`.

Conftest runs Rego policies on the Open Policy Agent (OPA) engine. Using Conftest therefore means using OPA in CI. The alternative was to call the `opa` CLI directly. Conftest was chosen because it reads YAML, Terraform and Dockerfiles without extra wiring, and it has a test runner for policies. Both use the same engine and the same Rego policies, so the policies can move to `opa` later without a rewrite.

OPA is not deployed in the cluster. Admission-time policies use Kyverno, as described in `k8s-policy-as-code`.

Admission-time policies stay in `k8s-policy-as-code`, written for Kyverno.

## Consequences

- Rego is used in this repository. This is a deliberate choice, and the portfolio's policy repository keeps Kyverno for admission.
- The same policy files can run against Terraform plans from `terraform-secure-eks` and manifests from `k8s-policy-as-code`, so the rules stay consistent.
- Each policy needs a passing and a failing test case, so the pipeline demonstrates both outcomes.
