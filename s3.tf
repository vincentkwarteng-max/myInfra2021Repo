resource "aws_s3_bucket" "my-s3-bucket" {
  bucket_prefix = var.bucket_prefix
  acl           = var.acl

  versioning {
    enabled = var.versioning
  }

  tags = var.tags
}
# Prevent public access to the S3 bucket
resource "aws_s3_bucket_public_access_block" "secure_bucket" {
  bucket = aws_s3_bucket.my-s3-bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
# Create a customer-managed KMS key
resource "aws_kms_key" "s3_key" {
  description             = "KMS key for S3 encryption"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  tags = {
    Name = "s3-encryption-key"
  }
}

# Create a KMS key alias
resource "aws_kms_alias" "s3_key_alias" {
  name          = "alias/devsecops-s3-key"
  target_key_id = aws_kms_key.s3_key.key_id
}
# Enable S3 server-side encryption using KMS
resource "aws_s3_bucket_server_side_encryption_configuration" "s3_encryption" {
  bucket = aws_s3_bucket.my-s3-bucket.id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = aws_kms_key.s3_key.arn
      sse_algorithm     = "aws:kms"
    }

    bucket_key_enabled = true
  }
}
# Create a dedicated S3 bucket for access logs
resource "aws_s3_bucket" "access_logs" {
  bucket_prefix = "devsecops-access-logs-"

  tags = {
    Name    = "S3-Access-Logs"
    Purpose = "Security-Auditing"
  }
}

# Block public access to the logging bucket
resource "aws_s3_bucket_public_access_block" "logs_secure" {
  bucket = aws_s3_bucket.access_logs.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Encrypt the logging bucket
resource "aws_s3_bucket_server_side_encryption_configuration" "logs_encryption" {
  bucket = aws_s3_bucket.access_logs.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}
# Allow S3 to deliver access logs
resource "aws_s3_bucket_policy" "logs_policy" {
  bucket = aws_s3_bucket.access_logs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "AllowS3LogDelivery"
      Effect = "Allow"

      Principal = {
        Service = "logging.s3.amazonaws.com"
      }

      Action = "s3:PutObject"

      Resource = "${aws_s3_bucket.access_logs.arn}/access-logs/*"

      Condition = {
        ArnLike = {
          "aws:SourceArn" = aws_s3_bucket.my-s3-bucket.arn
        }
      }
    }]
  })
}
# Enable S3 server access logging
resource "aws_s3_bucket_logging" "s3_logging" {
  bucket = aws_s3_bucket.my-s3-bucket.id

  target_bucket = aws_s3_bucket.access_logs.id
  target_prefix = "access-logs/"

  depends_on = [
    aws_s3_bucket_policy.logs_policy
  ]
}
# Configure lifecycle management for primary S3 bucket
resource "aws_s3_bucket_lifecycle_configuration" "s3_lifecycle" {
  bucket = aws_s3_bucket.my-s3-bucket.id

  rule {
    id     = "manage-object-lifecycle"
    status = "Enabled"

    filter {}

    noncurrent_version_expiration {
      noncurrent_days = 90
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

# Configure lifecycle management for access logs
resource "aws_s3_bucket_lifecycle_configuration" "logs_lifecycle" {
  bucket = aws_s3_bucket.access_logs.id

  rule {
    id     = "manage-log-retention"
    status = "Enabled"

    filter {}

    expiration {
      days = 365
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}
# Enable EventBridge notifications for primary S3 bucket
resource "aws_s3_bucket_notification" "s3_events" {
  bucket      = aws_s3_bucket.my-s3-bucket.id
  eventbridge = true
}

# Enable EventBridge notifications for access logs bucket
resource "aws_s3_bucket_notification" "logs_events" {
  bucket      = aws_s3_bucket.access_logs.id
  eventbridge = true
}

# Enable versioning for the access logs bucket
resource "aws_s3_bucket_versioning" "access_logs_versioning" {
  bucket = aws_s3_bucket.access_logs.id

  versioning_configuration {
    status = "Enabled"
  }
}
