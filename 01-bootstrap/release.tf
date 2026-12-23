# Release record: which image tag is currently deployed.
# The PIPELINE updates this value after each deploy; instances read it at boot.
resource "aws_ssm_parameter" "deployed_tag" {
  name        = "/capstone/app/deployed-tag"
  description = "Image tag of the last successful deploy (written by GitHub Actions)"
  type        = "String"
  value       = "e90f5da" # starting value only

  lifecycle {
    ignore_changes = [value] # the pipeline owns the value; Terraform must not reset it
  }
}

output "deployed_tag_param_name" {
  value = aws_ssm_parameter.deployed_tag.name
}
