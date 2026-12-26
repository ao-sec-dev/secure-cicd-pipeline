package terraform

import rego.v1

# Every aws_s3_bucket needs a public access block and a server-side
# encryption configuration declared under the same resource name.
# Same-name matching is a convention of this repository.

buckets := object.get(input, ["resource", "aws_s3_bucket"], {})

blocks := object.get(input, ["resource", "aws_s3_bucket_public_access_block"], {})

encryption := object.get(input, ["resource", "aws_s3_bucket_server_side_encryption_configuration"], {})

block_settings := [
	"block_public_acls",
	"block_public_policy",
	"ignore_public_acls",
	"restrict_public_buckets",
]

deny contains msg if {
	some name, _ in buckets
	not blocks[name]
	msg := sprintf("aws_s3_bucket.%s needs an aws_s3_bucket_public_access_block named %q", [name, name])
}

deny contains msg if {
	some name, settings in blocks
	some setting in block_settings
	settings[0][setting] != true
	msg := sprintf("aws_s3_bucket_public_access_block.%s must set %s to true", [name, setting])
}

deny contains msg if {
	some name, _ in buckets
	not encryption[name]
	msg := sprintf("aws_s3_bucket.%s needs an aws_s3_bucket_server_side_encryption_configuration named %q", [name, name])
}
