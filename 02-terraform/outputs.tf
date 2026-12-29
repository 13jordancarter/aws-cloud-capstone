output "vpc_id" {
  value = module.network.vpc_id
}

output "public_subnet_ids" {
  value = module.network.public_subnet_ids
}

output "instance_id" {
  value = module.compute.instance_id
}

output "public_ip" {
  value = module.compute.public_ip
}

output "config_bucket_name" {
  value = module.app_config.bucket_name
}

output "app_secret_param_name" {
  value = module.app_config.secret_param_name
}

output "app_log_group" {
  value = module.compute.log_group_name
}

output "cpu_alarm_name" {
  value = module.monitoring.cpu_alarm_name
}

output "dashboard_url" {
  value = "https://${var.aws_region}.console.aws.amazon.com/cloudwatch/home?region=${var.aws_region}#dashboards/dashboard/${module.monitoring.dashboard_name}"
}

output "alb_url" {
  value = "http://${module.alb.alb_dns_name}"
}
