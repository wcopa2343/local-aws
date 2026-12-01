resource "aws_s3_bucket" "main" {
  bucket        = "dh-set-${var.environment}-doodle"
  force_destroy = true
  tags          = var.common_tags
}

resource "aws_s3_bucket_lifecycle_configuration" "main" {
  bucket = aws_s3_bucket.main.id

  rule {
    id     = "expire-after-2-days"
    status = "Enabled"

    # "" = whole bucket (dev, staging); "share/" = only that folder (prod)
    filter {
      prefix = var.lifecycle_prefix
    }

    expiration {
      days = 2
    }
  }
}
