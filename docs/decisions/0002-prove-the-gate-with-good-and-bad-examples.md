# 0002. Prove the gate with good and bad examples

Status: accepted

## Context

A gate that only ever sees compliant input shows nothing: a pipeline with no working policies would also be green. The repository needs evidence that the gate blocks insecure input, and that the policies themselves are tested.

## Options considered

1. **Policies only.** Fewer files, but a reader cannot tell whether the policies run or catch anything.
2. **Unit tests only.** Proves the Rego logic, but not that CI wires the policies to real files.
3. **Unit tests plus a good and a bad example for each input type.** The good example must pass. The bad example must be rejected, and the check fails if it is accepted.

## Decision

Option 3.

- `examples/app/good` and `examples/iac/good` pass every check.
- `examples/app/bad` and `examples/iac/bad` break rules on purpose. They are marked as insecure in a comment.
- `scripts/check-gate.sh` runs the policies against the bad examples and fails if any of them is accepted or if the run fails for a reason other than a policy denial.
- Policies are split by input type, each in its own Rego package: `kubernetes`, `dockerfile` and `terraform`. Conftest runs each package against the matching files with `--namespace`, so a Kubernetes rule never runs on a Dockerfile.
- Each policy directory has a `_test.rego` file run with `conftest verify`.

## Consequences

- The bad examples are expected failures. They are never passed to kube-linter or built into an image.
- Adding a policy means adding a test and, when it covers a new rule, a violation in the matching bad example.
- Terraform is matched by resource name (the bucket and its public access block share a name). This is a convention of this repository, not a Terraform rule.
