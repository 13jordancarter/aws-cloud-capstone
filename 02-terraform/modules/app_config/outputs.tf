output "bucket_name" {
  value = aws_s3_bucket.config.bucket
}

output "bucket_arn" {
  value = aws_s3_bucket.config.arn
}

output "config_key" {
  value = aws_s3_object.message.key
}

output "secret_param_name" {
  value = aws_ssm_parameter.app_secret.name
}

output "secret_param_arn" {
  value = aws_ssm_parameter.app_secret.arn
}
