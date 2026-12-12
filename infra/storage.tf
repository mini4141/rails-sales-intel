resource "aws_ecr_repository" "images" {
  for_each             = toset(var.images)
  name                 = "${var.project}/${each.value}"
  image_tag_mutability = "MUTABLE"
  force_delete         = true
}

resource "random_id" "bucket" {
  byte_length = 3
}

# Uploaded CSV files.
resource "aws_s3_bucket" "imports" {
  bucket        = "${var.project}-imports-${random_id.bucket.hex}"
  force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "imports" {
  bucket                  = aws_s3_bucket.imports.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "imports" {
  bucket = aws_s3_bucket.imports.id
  rule {
    id     = "expire-imports"
    status = "Enabled"
    filter {}
    expiration {
      days = 1
    }
  }
}
