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

