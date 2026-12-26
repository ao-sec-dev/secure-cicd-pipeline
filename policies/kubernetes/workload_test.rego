package kubernetes_test

import data.kubernetes
import rego.v1

# A deployment that satisfies every policy in this directory.
good_container := {
	"name": "app",
	"image": "ghcr.io/ao-sec-dev/app:1.0.0",
	"resources": {"limits": {"cpu": "500m", "memory": "256Mi"}},
	"securityContext": {
		"runAsNonRoot": true,
		"allowPrivilegeEscalation": false,
		"privileged": false,
	},
}

deployment(container) := {
	"kind": "Deployment",
	"spec": {"template": {"spec": {"containers": [container]}}},
}

# Returns the good container with one field replaced. object.union merges
# nested objects, so the old value is removed first.
with_field(key, value) := object.union(object.remove(good_container, [key]), {key: value})

with_security(key, value) := with_field("securityContext", object.union(object.remove(good_container.securityContext, [key]), {key: value}))

test_good_workload_passes if {
	count(kubernetes.deny) == 0 with input as deployment(good_container)
}

test_non_workload_kinds_are_ignored if {
	count(kubernetes.deny) == 0 with input as {"kind": "Service", "spec": {}}
}

test_statefulset_is_checked if {
	input_sts := {"kind": "StatefulSet", "spec": {"template": {"spec": {"containers": [with_security("privileged", true)]}}}}
	count(kubernetes.deny) > 0 with input as input_sts
}

# no_privileged

test_privileged_container_denied if {
	msgs := kubernetes.deny with input as deployment(with_security("privileged", true))
	"container \"app\" must not be privileged" in msgs
}

test_missing_run_as_non_root_denied if {
	c := with_field("securityContext", {"allowPrivilegeEscalation": false})
	msgs := kubernetes.deny with input as deployment(c)
	"container \"app\" must set runAsNonRoot to true" in msgs
}

test_pod_level_run_as_non_root_accepted if {
	c := with_field("securityContext", {"allowPrivilegeEscalation": false})
	pod := {"kind": "Deployment", "spec": {"template": {"spec": {
		"securityContext": {"runAsNonRoot": true},
		"containers": [c],
	}}}}
	count(kubernetes.deny) == 0 with input as pod
}

test_privilege_escalation_allowed_denied if {
	msgs := kubernetes.deny with input as deployment(with_security("allowPrivilegeEscalation", true))
	"container \"app\" must set allowPrivilegeEscalation to false" in msgs
}

# require_resources

test_missing_cpu_limit_denied if {
	c := with_field("resources", {"limits": {"memory": "256Mi"}})
	msgs := kubernetes.deny with input as deployment(c)
	"container \"app\" must set a CPU limit" in msgs
}

test_missing_memory_limit_denied if {
	c := with_field("resources", {"limits": {"cpu": "500m"}})
	msgs := kubernetes.deny with input as deployment(c)
	"container \"app\" must set a memory limit" in msgs
}

# image_policy

test_latest_tag_denied if {
	c := with_field("image", "ghcr.io/ao-sec-dev/app:latest")
	msgs := kubernetes.deny with input as deployment(c)
	"container \"app\" must not use the latest tag" in msgs
}

test_untagged_image_denied if {
	c := with_field("image", "ghcr.io/ao-sec-dev/app")
	msgs := kubernetes.deny with input as deployment(c)
	"container \"app\" must pin its image \"ghcr.io/ao-sec-dev/app\" with a tag or a digest" in msgs
}

test_digest_image_accepted if {
	c := with_field("image", "ghcr.io/ao-sec-dev/app@sha256:0000000000000000000000000000000000000000000000000000000000000000")
	count(kubernetes.deny) == 0 with input as deployment(c)
}

test_unapproved_registry_denied if {
	c := with_field("image", "docker.io/library/nginx:1.27.3")
	msgs := kubernetes.deny with input as deployment(c)
	"container \"app\" uses image \"docker.io/library/nginx:1.27.3\" from a registry that is not approved" in msgs
}
