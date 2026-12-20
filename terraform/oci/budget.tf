resource "oci_budget_budget" "main" {
  provider       = oci.iam
  amount         = 1
  compartment_id = var.tenancy_ocid
  display_name   = "example-budget"
  reset_period   = "MONTHLY"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_budget_alert_rule" "main" {
  provider       = oci.iam
  budget_id      = oci_budget_budget.main.id
  threshold      = 0.01
  threshold_type = "ABSOLUTE"
  type           = "FORECAST"
  recipients     = "user@example.com"

  lifecycle {
    prevent_destroy = true
  }
}
