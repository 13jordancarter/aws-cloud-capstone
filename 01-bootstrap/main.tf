# Look up my account ID so the bucket name is globally unique
data "aws_caller_identity" "current" {}

resource "aws_s3_bucket" "tf_state" {
  bucket = "aws-cloud-capstone-tfstate-${data.aws_caller_identity.current.account_id}"

  # Safety net: Terraform refuses to delete this bucket
  lifecycle {
    prevent_destroy = true
  }
}

# Keep old versions of the state file so I can roll back
resource "aws_s3_bucket_versioning" "tf_state" {
  bucket = aws_s3_bucket.tf_state.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Encrypt state at rest
resource "aws_s3_bucket_server_side_encryption_configuration" "tf_state" {
  bucket = aws_s3_bucket.tf_state.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# State can contain secrets, so the bucket must never be public
resource "aws_s3_bucket_public_access_block" "tf_state" {
  bucket                  = aws_s3_bucket.tf_state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}


# ---------- ECR: private registry for the app image ----------
resource "aws_ecr_repository" "app" {
  name                 = "capstone-app"
  image_tag_mutability = "IMMUTABLE" # a tag can never be overwritten
  force_delete         = true        # lets me delete the repo at month end even if it has images

  image_scanning_configuration {
    scan_on_push = true # scan every pushed image for known vulnerabilities
  }

  encryption_configuration {
    encryption_type = "AES256"
  }
}


# Keep only the 10 newest images so storage never grows
resource "aws_ecr_lifecycle_policy" "app" {
  repository = aws_ecr_repository.app.name

  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Keep only the last 10 images"
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = 10
      }
      action = { type = "expire" }
    }]
  })
}
