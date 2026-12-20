# Events + Notifications: surface important tenancy changes by email.
# Events itself is free; Notifications includes 1,000 free email
# deliveries per month, far above this tenancy's change volume. The
# email subscription stays PENDING_CONFIRMATION until the recipient
# clicks the confirmation link sent by OCI.

resource "oci_ons_notification_topic" "observability" {
  compartment_id = local.compartment_id
  name           = "observability-events"
  description    = "Important tenancy change events for observability (compute / network / identity / object storage)."

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_ons_subscription" "admin_email" {
  compartment_id = local.compartment_id
  topic_id       = oci_ons_notification_topic.observability.id
  protocol       = "EMAIL"
  endpoint       = "user@example.com"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_events_rule" "important_changes" {
  compartment_id = var.tenancy_ocid
  display_name   = "observability-important-changes"
  description    = "Notify on compute, network, identity and object-storage service events across the tenancy."
  is_enabled     = true

  condition = jsonencode({
    serviceName = ["Compute", "Virtual Network", "Identity", "Object Storage"]
  })

  actions {
    actions {
      action_type = "ONS"
      is_enabled  = true
      topic_id    = oci_ons_notification_topic.observability.id
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}

# The Events service itself needs permission to publish to the topic.
resource "oci_identity_policy" "events_delivery" {
  provider       = oci.iam
  compartment_id = var.tenancy_ocid
  name           = "events-delivery"
  description    = "Allow the Events service to publish to observability notification topics"
  statements = [
    "Allow service cloudevents to use ons-topics in compartment AlwaysFreeCompaerment",
  ]

  lifecycle {
    prevent_destroy = true
  }
}
