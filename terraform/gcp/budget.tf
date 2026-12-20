data "google_project" "current" {
  provider   = google.operator
  project_id = var.project_id
}

resource "google_billing_budget" "project" {
  provider        = google.operator
  billing_account = var.billing_account_id
  display_name    = "${var.project_id} monthly budget"
  deletion_policy = "PREVENT"

  budget_filter {
    projects               = ["projects/${data.google_project.current.number}"]
    credit_types_treatment = "EXCLUDE_ALL_CREDITS"
  }

  amount {
    specified_amount {
      units = var.monthly_budget_amount.units
      nanos = var.monthly_budget_amount.nanos
    }
  }

  threshold_rules {
    threshold_percent = 0.5
    spend_basis       = "CURRENT_SPEND"
  }

  threshold_rules {
    threshold_percent = 0.8
    spend_basis       = "CURRENT_SPEND"
  }

  threshold_rules {
    threshold_percent = 1.0
    spend_basis       = "CURRENT_SPEND"
  }

  all_updates_rule {
    # provider 8.x は pubsub_topic か monitoring_notification_channels の明示を要求する。
    # 空listでproject Owner向けの既定通知だけを使う。
    monitoring_notification_channels = []
    enable_project_level_recipients  = true
  }

  depends_on = [google_project_service.managed]

  lifecycle {
    prevent_destroy = true
  }
}
