variable "name_prefix" {
  description = "Prefix for resource Name tags"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
}

variable "public_subnet_cidrs" {
  description = "One CIDR per public subnet (one per AZ)"
  type        = list(string)
}
