# Latest Amazon Linux 2023 AMI, published by AWS in Parameter Store.
# More reliable than AMI name filters, and SSM Agent comes preinstalled.
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# ---------- Security group: HTTP in, everything out, NO SSH ----------
resource "aws_security_group" "web" {
  name        = "${var.name_prefix}-web-sg"
  description = "Allow HTTP to the web app; no SSH (Session Manager only)"
  vpc_id      = var.vpc_id

  ingress {
    description     = "HTTP from the ALB only"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [var.alb_security_group_id]
  }

  egress {
    description = "All outbound (package installs, ECR, SSM, CloudWatch)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.name_prefix}-web-sg" }
}

# ---------- IAM role the EC2 instance "wears" ----------
resource "aws_iam_role" "ec2" {
  name = "${var.name_prefix}-ec2-role"

  # Trust policy: only the EC2 service may assume this role
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

# Lets Session Manager and Run Command manage the instance
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# ---------- CloudWatch Logs: where the container's output goes ----------
resource "aws_cloudwatch_log_group" "app" {
  name              = "/${var.name_prefix}/app"
  retention_in_days = 7 # keep costs near zero; logs auto-expire
}


# Least-privilege access for the app: pull its image, read its config, read its secret
resource "aws_iam_role_policy" "app_access" {
  name = "${var.name_prefix}-app-access"
  role = aws_iam_role.ec2.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "EcrLogin"
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*" # this action can't be scoped to a repo
      },
      {
        Sid    = "EcrPullAppImage"
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage"
        ]
        Resource = var.ecr_repository_arn
      },
      {
        Sid      = "ReadAppConfig"
        Effect   = "Allow"
        Action   = "s3:GetObject"
        Resource = "${var.config_bucket_arn}/config/*" # only the config/ prefix
      },
      {
        Sid      = "ReadAppSecret"
        Effect   = "Allow"
        Action   = "ssm:GetParameter"
        Resource = var.secret_param_arn
      },
      {
        Sid    = "WriteAppLogs"
        Effect = "Allow"
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "${aws_cloudwatch_log_group.app.arn}:*"
      },
      {
        Sid      = "ReadDeployedTag"
        Effect   = "Allow"
        Action   = "ssm:GetParameter"
        Resource = var.deployed_tag_param_arn
      }
    ]
  })
}

# The "wrapper" that attaches a role to an EC2 instance
resource "aws_iam_instance_profile" "ec2" {
  name = "${var.name_prefix}-ec2-profile"
  role = aws_iam_role.ec2.name
}

# ---------- EC2 instance ----------
resource "aws_instance" "app" {
  ami                    = data.aws_ssm_parameter.al2023.value
  instance_type          = var.instance_type
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [aws_security_group.web.id]
  iam_instance_profile   = aws_iam_instance_profile.ec2.name

  # Require IMDSv2 (session tokens) - blocks a common credential-theft trick
  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 2 # lets Docker containers reach IMDS for role credentials
  }

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
    encrypted   = true
  }

  # Runs once at first boot: install and start Docker
  user_data = templatefile("${path.module}/user_data.sh.tftpl", {
    aws_region         = var.aws_region
    ecr_registry       = split("/", var.ecr_repository_url)[0]
    ecr_repository_url = var.ecr_repository_url
    deployed_tag_param = var.deployed_tag_param_name
    config_bucket      = var.config_bucket_name
    param_name         = var.secret_param_name
    log_group_name     = aws_cloudwatch_log_group.app.name
  })
  user_data_replace_on_change = true # new script → new instance
}
