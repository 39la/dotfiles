resource "google_monitoring_dashboard" "cloud_logs" {
  provider = google.operator
  project  = var.project_id

  dashboard_json = jsonencode({
    displayName = var.dashboard_display_name
    gridLayout = {
      columns = "2"
      widgets = [
        {
          title = "Cloud Logging source"
          logsPanel = {
            filter = "logName=\"projects/${var.project_id}/logs/${var.canary_log_name}\""
          }
        },
        {
          title = "Pub/Sub unacked messages"
          xyChart = {
            dataSets = [{
              timeSeriesQuery = {
                timeSeriesFilter = {
                  filter = "resource.type=\"pubsub_subscription\" AND resource.labels.subscription_id=\"${var.subscription_name}\" AND metric.type=\"pubsub.googleapis.com/subscription/num_unacked_messages_by_region\""
                  aggregation = {
                    perSeriesAligner   = "ALIGN_SUM"
                    crossSeriesReducer = "REDUCE_SUM"
                  }
                }
              }
              plotType = "LINE"
            }]
          }
        },
        {
          title = "Oldest unacked message age"
          xyChart = {
            dataSets = [{
              timeSeriesQuery = {
                timeSeriesFilter = {
                  filter = "resource.type=\"pubsub_subscription\" AND resource.labels.subscription_id=\"${var.subscription_name}\" AND metric.type=\"pubsub.googleapis.com/subscription/oldest_unacked_message_age\""
                  aggregation = {
                    perSeriesAligner   = "ALIGN_MAX"
                    crossSeriesReducer = "REDUCE_MAX"
                  }
                }
              }
              plotType = "LINE"
            }]
          }
        },
        {
          text = {
            content = "**Cloud Logging → Pub/Sub → Alloy**\n\nAlloyはCloud Logging本文をVictoriaLogsへlocal-onlyで保存します。Cloud Trace canaryは[Cloud Trace](https://console.cloud.google.com/traces/list?project=${var.project_id})または既存の外部destination matrixで確認します。"
            format  = "MARKDOWN"
          }
        }
      ]
    }
  })

  lifecycle {
    prevent_destroy = true
  }
}
