locals {
  # Same immutable-ID format as the deploy role (lesson from November)
  repo_sub_prefix = "repo:13jordancarter@272391280/aws-cloud-capstone@1478727561"
  state_bucket    = aws_s3_bucket.tf_state.bucket
}

# =========================================================
# PLAN role: read-only. Used on pull requests and on main
# =========================================================
resource "aws_iam_role" "tf_plan" {
  name = "capstone-github-terraform-plan"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = data.aws_iam_openid_connect_provider.github.arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          "token.actions.githubusercontent.com:sub" = [
            "${local.repo_sub_prefix}:pull_request",       # plans on PRs
            "${local.repo_sub_prefix}:ref:refs/heads/main" # plan before apply on main
          ]
        }
      }
    }]
  })
}

# Read everything (needed to compare real AWS against the code)
resource "aws_iam_role_policy_attachment" "tf_plan_readonly" {
  role       = aws_iam_role.tf_plan.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

# Plus: read state, and create/delete ONLY the lock file
resource "aws_iam_role_policy" "tf_plan_state" {
  name = "terraform-state-access"
  role = aws_iam_role.tf_plan.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ListStateBucket"
        Effect   = "Allow"
        Action   = "s3:ListBucket"
        Resource = aws_s3_bucket.tf_state.arn
      },
      {
        Sid      = "ReadState"
        Effect   = "Allow"
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.tf_state.arn}/capstone/*"
      },
      {
        Sid      = "ManageLockFileOnly"
        Effect   = "Allow"
        Action   = ["s3:PutObject", "s3:DeleteObject"]
        Resource = "${aws_s3_bucket.tf_state.arn}/capstone/terraform.tfstate.tflock"
      }
    ]
  })
}

# =========================================================
# APPLY role: changes infrastructure. Only from the approved "dev" environment
# =========================================================
resource "aws_iam_role" "tf_apply" {
  name = "capstone-github-terraform-apply"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = data.aws_iam_openid_connect_provider.github.arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          "token.actions.githubusercontent.com:sub" = "${local.repo_sub_prefix}:environment:dev"
        }
      }
    }]
  })
}

# Broad AWS access, but PowerUser excludes IAM...
resource "aws_iam_role_policy_attachment" "tf_apply_poweruser" {
  role       = aws_iam_role.tf_apply.name
  policy_arn = "arn:aws:iam::aws:policy/PowerUserAccess"
}

# ...so add IAM back ONLY for the project's own roles and instance profiles
resource "aws_iam_role_policy" "tf_apply_iam" {
  name = "manage-capstone-iam-only"
  role = aws_iam_role.tf_apply.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "ManageCapstoneDevIam"
      Effect = "Allow"
      Action = "iam:*"
      Resource = [
        "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/capstone-dev-*",
        "arn:aws:iam::${data.aws_caller_identity.current.account_id}:instance-profile/capstone-dev-*"
      ]
    }]
  })
}
