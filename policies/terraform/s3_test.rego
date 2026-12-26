package terraform_test

import data.terraform
import rego.v1

all_blocked := {
	"block_public_acls": true,
	"block_public_policy": true,
	"ignore_public_acls": true,
	"restrict_public_buckets": true,
}

good := {"resource": {
	"aws_s3_bucket": {"logs": [{"bucket": "example"}]},
	"aws_s3_bucket_public_access_block": {"logs": [all_blocked]},
	"aws_s3_bucket_server_side_encryption_configuration": {"logs": [{"rule": []}]},
}}

test_good_bucket_passes if {
	count(terraform.deny) == 0 with input as good
}

test_no_buckets_passes if {
	count(terraform.deny) == 0 with input as {"resource": {}}
}

test_missing_public_access_block_denied if {
	bad := {"resource": {
		"aws_s3_bucket": {"logs": [{"bucket": "example"}]},
		"aws_s3_bucket_server_side_encryption_configuration": {"logs": [{"rule": []}]},
	}}
	msgs := terraform.deny with input as bad
	"aws_s3_bucket.logs needs an aws_s3_bucket_public_access_block named \"logs\"" in msgs
}

test_open_public_access_setting_denied if {
	open := object.union(all_blocked, {"restrict_public_buckets": false})
	bad := object.union(good, {"resource": {"aws_s3_bucket_public_access_block": {"logs": [open]}}})
	msgs := terraform.deny with input as bad
	"aws_s3_bucket_public_access_block.logs must set restrict_public_buckets to true" in msgs
}

test_missing_encryption_denied if {
	bad := {"resource": {
		"aws_s3_bucket": {"logs": [{"bucket": "example"}]},
		"aws_s3_bucket_public_access_block": {"logs": [all_blocked]},
	}}
	msgs := terraform.deny with input as bad
	"aws_s3_bucket.logs needs an aws_s3_bucket_server_side_encryption_configuration named \"logs\"" in msgs
}
