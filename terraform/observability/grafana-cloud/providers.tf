provider "grafana" {
  alias                     = "cloud"
  cloud_access_policy_token = var.operator_token
}

provider "grafana" {
  alias = "stack"
  url   = var.stack_url
  auth  = var.stack_token
}
