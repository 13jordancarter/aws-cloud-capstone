variable "name_prefix" {
  type = string
}

variable "config_message" {
  description = "Text stored in the S3 config file"
  type        = string
}

variable "app_secret" {
  description = "Secret value stored in SSM Parameter Store"
  type        = string
  sensitive   = true # Terraform hides it in plan/apply output
}
