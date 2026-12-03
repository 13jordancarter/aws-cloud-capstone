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
