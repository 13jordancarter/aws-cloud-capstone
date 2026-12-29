variable "name_prefix" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  description = "Subnets in at least 2 AZs (an ALB requires this)"
  type        = list(string)
}
