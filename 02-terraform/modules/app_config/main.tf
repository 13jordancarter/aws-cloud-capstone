data "aws_caller_identity" "current" {}

# ---------- S3: app config file ----------
resource "aws_s3_bucket" "config" {
  bucket        = "${var.name_prefix}-config-${data.aws_caller_identity.current.account_id}"
  force_destroy = true # allow nightly destroy even with files inside
}

resource "aws_s3_bucket_public_access_block" "config" {
  bucket                  = aws_s3_bucket.config.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# The file the app reads at /info
resource "aws_s3_object" "message" {
  bucket       = aws_s3_bucket.config.id
  key          = "config/message.txt"
  content      = var.config_message
  content_type = "text/plain"
}

# ---------- SSM Parameter Store: encrypted secret ----------
resource "aws_ssm_parameter" "app_secret" {
  name        = "/${var.name_prefix}/app/secret"
  description = "Demo secret read by the app"
  type        = "SecureString" # encrypted with the AWS-managed KMS key
  value       = var.app_secret
}
