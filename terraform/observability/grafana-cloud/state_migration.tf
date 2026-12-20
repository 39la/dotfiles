# These resources moved to the grafana-cloud-access root. The non-destructive removed
# blocks prevent the dashboard root from destroying them before their state is
# migrated. Tokens and keys are rotated from the new root; revoke the old values
# after cutover.
#
# Before the first post-migration plan/apply of this root, remove every moved
# resource that still exists with `./terraform/tofu.sh <root> state rm`.
# OpenTofu refreshes removed resources before forgetting them, but the old
# provider alias or permissions may no longer exist in this root. These blocks
# are a non-destructive guard, not an automatic state migration.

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
