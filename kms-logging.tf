data "aws_caller_identity" "logging" {}

data "aws_region" "logging" {}

resource "aws_kms_key" "cloudwatch_logs" {
  description             = "KMS key for CloudWatch VPC Flow Logs"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "EnableIAMPermissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.logging.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "AllowCloudWatchLogs"
        Effect = "Allow"
        Principal = {
          Service = "logs.${data.aws_region.logging.region}.amazonaws.com"
        }
        Action = [
          "kms:Encrypt*",
          "kms:Decrypt*",
          "kms:ReEncrypt*",
          "kms:GenerateDataKey*",
          "kms:Describe*"
        ]
        Resource = "*"
        Condition = {
          ArnEquals = {
            "kms:EncryptionContext:aws:logs:arn" = "arn:aws:logs:${data.aws_region.logging.region}:${data.aws_caller_identity.logging.account_id}:log-group:/aws/vpc/devsecops-flow-logs"
          }
        }
      }
    ]
  })

  tags = {
    Name = "devsecops-cloudwatch-key"
  }
}

resource "aws_kms_alias" "cloudwatch_logs" {
  name          = "alias/devsecops-cloudwatch-logs"
  target_key_id = aws_kms_key.cloudwatch_logs.key_id
}
