package kubernetes

import rego.v1

deny contains msg if {
	some container in containers
	not container.resources.limits.cpu
	msg := sprintf("container %q must set a CPU limit", [container.name])
}

deny contains msg if {
	some container in containers
	not container.resources.limits.memory
	msg := sprintf("container %q must set a memory limit", [container.name])
}
