package kubernetes

import rego.v1

# Images must come from an approved registry prefix and must be pinned
# by a tag other than "latest", or by a digest.
approved_registries := {"ghcr.io/ao-sec-dev/"}

has_digest(image) if contains(image, "@sha256:")

# The tag is the part after the colon in the last path segment, so a
# registry port such as "registry:5000/app" is not read as a tag.
image_tag(image) := tag if {
	not has_digest(image)
	segments := split(image, "/")
	parts := split(segments[count(segments) - 1], ":")
	count(parts) == 2
	tag := parts[1]
}

approved(image) if {
	some prefix in approved_registries
	startswith(image, prefix)
}

deny contains msg if {
	some container in containers
	not approved(container.image)
	msg := sprintf("container %q uses image %q from a registry that is not approved", [container.name, container.image])
}

deny contains msg if {
	some container in containers
	not has_digest(container.image)
	not image_tag(container.image)
	msg := sprintf("container %q must pin its image %q with a tag or a digest", [container.name, container.image])
}

deny contains msg if {
	some container in containers
	image_tag(container.image) == "latest"
	msg := sprintf("container %q must not use the latest tag", [container.name])
}
