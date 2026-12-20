# These resources moved to the gcp-iam root. The non-destructive removed
# blocks prevent the workload root from destroying them before their state is
# migrated. Key resources are intentionally forgotten here and rotated from
# gcp-iam; revoke the old keys after cutover.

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
