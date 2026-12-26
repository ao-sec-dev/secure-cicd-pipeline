package kubernetes

import rego.v1

# Shared helpers for the Kubernetes policies in this directory.

workload_kinds := {"Deployment", "StatefulSet", "DaemonSet"}

is_workload if input.kind in workload_kinds

pod_spec := input.spec.template.spec

containers contains container if {
	is_workload
	some container in pod_spec.containers
}
