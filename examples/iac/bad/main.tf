# Intentionally insecure. The pipeline must reject this file.
resource "aws_s3_bucket" "public" {
  bucket = "example-public-123456789012"
}

resource "aws_s3_bucket_public_access_block" "public" {
  bucket                  = aws_s3_bucket.public.id
  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}
