# These resources moved to the gcp-iam root. The non-destructive removed
# blocks prevent the workload root from destroying them before their state is
# migrated. Key resources are intentionally forgotten here and rotated from
# gcp-iam; revoke the old keys after cutover.
#
# Before the first post-migration plan/apply of this root, remove every moved
# resource that still exists with `./terraform/tofu.sh <root> state rm`.
# OpenTofu refreshes removed resources before forgetting them, but the old
# provider alias or permissions may no longer exist in this root. These blocks
# are a non-destructive guard, not an automatic state migration.

removed {
  from = google_service_account.operator

  lifecycle {
    destroy = false
  }
}

removed {
  from = google_service_account.runtime

  lifecycle {
    destroy = false
  }
}

removed {
  from = google_project_iam_custom_role.operator

  lifecycle {
    destroy = false
  }
}

removed {
  from = google_project_iam_member.operator

  lifecycle {
    destroy = false
  }
}

removed {
  from = google_service_account_iam_member.operator_impersonation

  lifecycle {
    destroy = false
  }
}

removed {
  from = google_service_account_iam_member.operator_attaches_runtime

  lifecycle {
    destroy = false
  }
}

removed {
  from = google_project_iam_member.runtime

  lifecycle {
    destroy = false
  }
}

removed {
  from = google_project_iam_binding.legacy_editor

  lifecycle {
    destroy = false
  }
}

removed {
  from = google_service_account.grafana_monitoring

  lifecycle {
    destroy = false
  }
}

removed {
  from = google_project_iam_member.grafana_monitoring

  lifecycle {
    destroy = false
  }
}

removed {
  from = google_service_account_key.grafana_monitoring

  lifecycle {
    destroy = false
  }
}
