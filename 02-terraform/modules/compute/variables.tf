variable "name_prefix" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_id" {
  description = "Public subnet to launch the instance in"
  type        = string
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "allowed_http_cidrs" {
  description = "Who can reach the web app on port 80"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "ecr_repository_arn" {
  description = "ECR repo the instance may pull from"
  type        = string
}

variable "config_bucket_arn" {
  description = "S3 bucket holding app config"
  type        = string
}

variable "secret_param_arn" {
  description = "SSM parameter the app may read"
  type        = string
}

variable "aws_region" {
  type = string
}

variable "ecr_repository_url" {
  type = string
}

variable "deployed_tag_param_name" {
  description = "SSM parameter holding the tag to deploy at boot"
  type        = string
}

variable "deployed_tag_param_arn" {
  type = string
}

variable "config_bucket_name" {
  type = string
}

variable "secret_param_name" {
  type = string
}

variable "alb_security_group_id" {
  description = "Only this security group may reach the instance on port 80"
  type        = string
}
