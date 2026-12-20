# These resources moved to the datadog-access root. The non-destructive removed
# blocks prevent the dashboard root from destroying them before their state is
# migrated. Tokens and keys are rotated from the new root; revoke the old values
# after cutover.

removed {
  from = datadog_api_key.observability_ingest

  lifecycle {
    destroy = false
  }
}

removed {
  from = datadog_application_key.terraform_operator

  lifecycle {
    destroy = false
  }
}

