data "google_project" "current" {
  project_id = var.project_id

  depends_on = [google_project_service.observability]
}

resource "google_pubsub_topic" "logs" {
  provider = google.operator
  project  = var.project_id
  name     = var.topic_name

  depends_on = [google_project_service.observability]

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_pubsub_subscription" "logs" {
  provider                   = google.operator
  project                    = var.project_id
  name                       = var.subscription_name
  topic                      = google_pubsub_topic.logs.id
  ack_deadline_seconds       = 60
  message_retention_duration = "604800s"

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_pubsub_subscription_iam_member" "runtime" {
  provider     = google.operator
  project      = var.project_id
  subscription = google_pubsub_subscription.logs.name
  role         = "roles/pubsub.subscriber"
  member       = "serviceAccount:${google_service_account.runtime.email}"

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_logging_project_sink" "logs" {
  provider               = google.operator
  project                = var.project_id
  name                   = var.sink_name
  destination            = "pubsub.googleapis.com/${google_pubsub_topic.logs.id}"
  unique_writer_identity = true

  # AlloyのCloud Logging canary、runtime/operator、sink writerの監査を除外する。
  filter = <<-EOT
    NOT logName="projects/${var.project_id}/logs/${var.canary_log_name}"
    AND NOT protoPayload.authenticationInfo.principalEmail="${google_service_account.runtime.email}"
    AND NOT protoPayload.authenticationInfo.principalEmail="${google_service_account.operator.email}"
    AND NOT protoPayload.authenticationInfo.principalEmail="service-${data.google_project.current.number}@gcp-sa-logging.iam.gserviceaccount.com"
  EOT

  depends_on = [google_pubsub_subscription_iam_member.runtime]

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_iam_member" "sink_writer" {
  project = var.project_id
  role    = "roles/pubsub.publisher"
  member  = google_logging_project_sink.logs.writer_identity

  lifecycle {
    prevent_destroy = true
  }
}
