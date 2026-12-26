# Registry-level scanning config. This OVERRIDES each repository's scanOnPush flag,
# so the scan rule must live here. (An empty rule list = nothing scanned on push.)
resource "aws_ecr_registry_scanning_configuration" "main" {
  scan_type = "BASIC"

  rule {
    scan_frequency = "SCAN_ON_PUSH"
    repository_filter {
      filter      = "capstone-app"
      filter_type = "WILDCARD"
    }
  }
}
