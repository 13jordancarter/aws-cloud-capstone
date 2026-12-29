locals {
  name_prefix = "${var.project_name}-${var.environment}" # e.g. capstone-dev
}

module "network" {
  source = "./modules/network"

  name_prefix         = local.name_prefix
  vpc_cidr            = "10.0.0.0/16"
  public_subnet_cidrs = ["10.0.1.0/24", "10.0.2.0/24"]
}


module "alb" {
  source = "./modules/alb"

  name_prefix       = local.name_prefix
  vpc_id            = module.network.vpc_id
  public_subnet_ids = module.network.public_subnet_ids
}

# ECR lives in 01-bootstrap; look it up by name instead of sharing state
data "aws_ecr_repository" "app" {
  name = "capstone-app"
}


# Release record lives in 01-bootstrap; the pipeline keeps it up to date
data "aws_ssm_parameter" "deployed_tag" {
  name = "/capstone/app/deployed-tag"
}

module "compute" {
  source = "./modules/compute"

  name_prefix             = local.name_prefix
  vpc_id                  = module.network.vpc_id
  subnet_id               = module.network.public_subnet_ids[0]
  ecr_repository_arn      = data.aws_ecr_repository.app.arn
  config_bucket_arn       = module.app_config.bucket_arn
  secret_param_arn        = module.app_config.secret_param_arn
  aws_region              = var.aws_region
  ecr_repository_url      = data.aws_ecr_repository.app.repository_url
  deployed_tag_param_name = data.aws_ssm_parameter.deployed_tag.name
  deployed_tag_param_arn  = data.aws_ssm_parameter.deployed_tag.arn
  config_bucket_name      = module.app_config.bucket_name
  secret_param_name       = module.app_config.secret_param_name
  alb_security_group_id   = module.alb.alb_security_group_id
}


module "app_config" {
  source = "./modules/app_config"

  name_prefix    = local.name_prefix
  config_message = var.config_message
  app_secret     = var.app_secret
}


module "monitoring" {
  source = "./modules/monitoring"

  name_prefix             = local.name_prefix
  aws_region              = var.aws_region
  instance_id             = module.compute.instance_id
  log_group_name          = module.compute.log_group_name
  alert_email             = var.alert_email
  alb_arn_suffix          = module.alb.alb_arn_suffix
  target_group_arn_suffix = module.alb.target_group_arn_suffix
}


# Register the instance with the ALB (lives in the root to avoid a module cycle)
resource "aws_lb_target_group_attachment" "app" {
  target_group_arn = module.alb.target_group_arn
  target_id        = module.compute.instance_id
  port             = 80
}
