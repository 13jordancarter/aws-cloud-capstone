terraform {
  backend "s3" {
    bucket       = "aws-cloud-capstone-tfstate-713863148414"
    key          = "capstone/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
