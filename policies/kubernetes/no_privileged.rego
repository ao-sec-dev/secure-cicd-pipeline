package kubernetes

import rego.v1

deny contains msg if {
	some container in containers
	container.securityContext.privileged == true
	msg := sprintf("container %q must not be privileged", [container.name])
}

deny contains msg if {
	some container in containers
	not pod_spec.securityContext.runAsNonRoot == true
	not container.securityContext.runAsNonRoot == true
	msg := sprintf("container %q must set runAsNonRoot to true", [container.name])
}

deny contains msg if {
	some container in containers
	not container.securityContext.allowPrivilegeEscalation == false
	msg := sprintf("container %q must set allowPrivilegeEscalation to false", [container.name])
}
