# These resources moved to the grafana-cloud-access root. The non-destructive removed
# blocks prevent the dashboard root from destroying them before their state is
# migrated. Tokens and keys are rotated from the new root; revoke the old values
# after cutover.

removed {
  from = grafana_cloud_access_policy.terraform_operator

  lifecycle {
    destroy = false
  }
}

removed {
  from = grafana_cloud_access_policy_token.terraform_operator

  lifecycle {
    destroy = false
  }
}

removed {
  from = grafana_cloud_access_policy.ingest

  lifecycle {
    destroy = false
  }
}

removed {
  from = grafana_cloud_access_policy_token.ingest

  lifecycle {
    destroy = false
  }
}

removed {
  from = grafana_cloud_stack_service_account.dashboard

  lifecycle {
    destroy = false
  }
}

removed {
  from = grafana_cloud_stack_service_account_token.dashboard

  lifecycle {
    destroy = false
  }
}

