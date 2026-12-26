package dockerfile_test

import data.dockerfile
import rego.v1

from_cmd(image) := {"Cmd": "from", "Value": [image]}

user_cmd(user) := {"Cmd": "user", "Value": [user]}

test_good_dockerfile_passes if {
	count(dockerfile.deny) == 0 with input as [from_cmd("busybox:1.36.1"), user_cmd("10001")]
}

test_missing_user_denied if {
	msgs := dockerfile.deny with input as [from_cmd("busybox:1.36.1")]
	"Dockerfile must set a non-root USER" in msgs
}

test_root_user_denied if {
	msgs := dockerfile.deny with input as [from_cmd("busybox:1.36.1"), user_cmd("root")]
	"Dockerfile must not end with USER root" in msgs
}

test_last_user_wins if {
	count(dockerfile.deny) == 0 with input as [from_cmd("busybox:1.36.1"), user_cmd("root"), user_cmd("10001")]
}

test_untagged_base_denied if {
	msgs := dockerfile.deny with input as [from_cmd("busybox"), user_cmd("10001")]
	"base image \"busybox\" must be pinned with a tag or a digest" in msgs
}

test_latest_base_denied if {
	msgs := dockerfile.deny with input as [from_cmd("busybox:latest"), user_cmd("10001")]
	"base image must not use the latest tag" in msgs
}

test_registry_port_is_not_a_tag if {
	msgs := dockerfile.deny with input as [from_cmd("registry.example.com:5000/busybox"), user_cmd("10001")]
	"base image \"registry.example.com:5000/busybox\" must be pinned with a tag or a digest" in msgs
}
