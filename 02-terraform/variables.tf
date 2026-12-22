variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name, used in tags and resource names"
  type        = string
  default     = "dev"
}

variable "project_name" {
  description = "Prefix for resource names"
  type        = string
  default     = "capstone"
}


variable "config_message" {
  description = "Message stored in the S3 config file"
  type        = string
  default     = "Hello from the S3 config file!"
}

variable "app_secret" {
  description = "Demo secret stored in SSM (set in terraform.tfvars, never commit)"
  type        = string
  sensitive   = true
}

variable "image_tag" {
  description = "Which image tag to deploy from ECR"
  type        = string
}

variable "alert_email" {
  description = "Where alarm emails go (set in terraform.tfvars)"
  type        = string
}
