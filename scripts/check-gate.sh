#!/usr/bin/env bash
# Proves the gate blocks insecure input. Every file under examples/*/bad must
# be rejected by its policies. The script fails if any of them is accepted.
set -u

cd "$(dirname "$0")/.."

failures=0
out="$(mktemp)"
trap 'rm -f "$out"' EXIT

expect_rejected() {
  local description="$1"
  shift
  if "$@" >"$out" 2>&1; then
    echo "ERROR: ${description} was accepted, the gate did not block it"
    failures=$((failures + 1))
  elif ! grep -q "FAIL" "$out"; then
    echo "ERROR: ${description} failed without a policy denial:"
    cat "$out"
    failures=$((failures + 1))
  else
    echo "OK: ${description} was rejected"
    sed 's/^/    /' "$out"
  fi
}

expect_rejected "bad Kubernetes manifest" \
  conftest test --no-color examples/app/bad/manifests --policy policies/kubernetes --namespace kubernetes
expect_rejected "bad Dockerfile" \
  conftest test --no-color examples/app/bad/Dockerfile --policy policies/dockerfile --namespace dockerfile
expect_rejected "bad Terraform" \
  conftest test --no-color examples/iac/bad/main.tf --parser hcl2 --policy policies/terraform --namespace terraform

if [ "$failures" -ne 0 ]; then
  exit 1
fi
echo "The gate blocked every bad example."
