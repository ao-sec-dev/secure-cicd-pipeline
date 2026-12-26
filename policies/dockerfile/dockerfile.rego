package dockerfile

import rego.v1

root_users := {"root", "0"}

instructions(cmd) := [c | some c in input; lower(c.Cmd) == cmd]

deny contains msg if {
	count(instructions("user")) == 0
	msg := "Dockerfile must set a non-root USER"
}

deny contains msg if {
	users := instructions("user")
	last := users[count(users) - 1]
	lower(last.Value[0]) in root_users
	msg := "Dockerfile must not end with USER root"
}

deny contains msg if {
	some from in instructions("from")
	image := from.Value[0]
	image != "scratch"
	not contains(image, "@sha256:")
	not has_tag(image)
	msg := sprintf("base image %q must be pinned with a tag or a digest", [image])
}

deny contains msg if {
	some from in instructions("from")
	endswith(from.Value[0], ":latest")
	msg := "base image must not use the latest tag"
}

has_tag(image) if {
	segments := split(image, "/")
	count(split(segments[count(segments) - 1], ":")) == 2
}
