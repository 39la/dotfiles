# The Events service itself needs permission to publish to the topic.
resource "oci_identity_policy" "events_delivery" {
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
