variable "name_prefix" {
  type = string
}

variable "aws_region" {
  type = string
}

variable "instance_id" {
  type = string
}

variable "log_group_name" {
  type = string
}

variable "alert_email" {
  description = "Email address that receives alarm notifications"
  type        = string
}

variable "cpu_threshold" {
  description = "CPU % that triggers the alarm"
  type        = number
  default     = 70
}

variable "alb_arn_suffix" {
  description = "ALB identifier used by CloudWatch metrics"
  type        = string
}

variable "target_group_arn_suffix" {
  description = "Target group identifier used by CloudWatch metrics"
  type        = string
}
