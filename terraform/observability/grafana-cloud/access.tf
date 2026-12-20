data "grafana_cloud_stack" "stack" {
  provider = grafana.cloud
  slug     = var.stack_slug
}

resource "grafana_cloud_access_policy" "terraform_operator" {
  provider     = grafana.cloud
  name         = "dotfiles-terraform"
  display_name = "Dotfiles Terraform operator"
  region       = var.cloud_region
  scopes = [
    "accesspolicies:delete",
    "accesspolicies:read",
    "accesspolicies:write",
    "stack-service-accounts:write",
    "stacks:read",
  ]

  realm {
    type       = "org"
    identifier = tostring(var.organization_id)
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "grafana_cloud_access_policy_token" "terraform_operator" {
  provider         = grafana.cloud
  name             = "dotfiles-terraform-token"
  display_name     = "Dotfiles Terraform operator token"
  region           = var.cloud_region
  access_policy_id = grafana_cloud_access_policy.terraform_operator.policy_id

  lifecycle {
    prevent_destroy = true
  }
}

resource "grafana_cloud_access_policy" "ingest" {
  provider     = grafana.cloud
  name         = "dotfiles-observability-ingest"
  display_name = "Dotfiles observability ingest"
  region       = var.cloud_region
  scopes = [
    "logs:write",
    "metrics:write",
    "profiles:write",
    "traces:write",
  ]

  realm {
    type       = "stack"
    identifier = data.grafana_cloud_stack.stack.id
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "grafana_cloud_access_policy_token" "ingest" {
  provider         = grafana.cloud
  name             = "dotfiles-observability-ingest-token"
  display_name     = "Dotfiles observability ingest token"
  region           = var.cloud_region
  access_policy_id = grafana_cloud_access_policy.ingest.policy_id

  lifecycle {
    prevent_destroy = true
  }
}

resource "grafana_cloud_stack_service_account" "dashboard" {
  provider    = grafana.cloud
  stack_slug  = var.stack_slug
  name        = "dotfiles-dashboard"
  role        = "Editor"
  is_disabled = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "grafana_cloud_stack_service_account_token" "dashboard" {
  provider           = grafana.cloud
  stack_slug         = var.stack_slug
  name               = "dotfiles-dashboard-token"
  service_account_id = grafana_cloud_stack_service_account.dashboard.id

  lifecycle {
    prevent_destroy = true
  }
}
