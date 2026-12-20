# OCI Logging: the tenancy previously had no log group at all, so VCN Flow
# Logs and Object Storage access logs had nowhere to land. Everything here
# stays inside the Logging free tier (first 10 GB of log storage per month
# free, shared across all logs): retention is the minimum 30 days and the
# public subnet — which carries Tor / Minecraft / egress traffic — is
# funnelled through a capture filter that keeps every REJECT record but
# only samples ACCEPT records.

resource "oci_logging_log_group" "observability" {
  compartment_id = local.compartment_id
  display_name   = "observability"
  description    = "Flow logs and service access logs for the Always Free tenancy (free-tier Logging, 30d retention)."

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_capture_filter" "flow_logs_public" {
  compartment_id = local.compartment_id
  display_name   = "flow-logs-public-subnet"
  filter_type    = "FLOWLOG"

  # Rejected traffic is the security signal and is low volume: keep all.
  flow_log_capture_filter_rules {
    is_enabled    = true
    priority      = 0
    rule_action   = "INCLUDE"
    flow_log_type = "REJECT"
    sampling_rate = 1
  }

  # Accepted traffic on this subnet is dominated by Tor / Minecraft /
  # proxy flows: sample 1 in 100 to stay well inside the free tier.
  flow_log_capture_filter_rules {
    is_enabled    = true
    priority      = 1
    rule_action   = "INCLUDE"
    flow_log_type = "ACCEPT"
    sampling_rate = 100
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_logging_log" "flow_logs_public" {
  display_name = "flow-logs-public-subnet"
  log_group_id = oci_logging_log_group.observability.id
  log_type     = "SERVICE"
  is_enabled   = true

  configuration {
    compartment_id = local.compartment_id
    source {
      category    = "all"
      resource    = oci_core_subnet.public.id
      service     = "flowlogs"
      source_type = "OCISERVICE"
      parameters = {
        capture_filter_id = oci_core_capture_filter.flow_logs_public.id
      }
    }
  }

  retention_duration = 30

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_logging_log" "flow_logs_lab" {
  display_name = "flow-logs-lab-private"
  log_group_id = oci_logging_log_group.observability.id
  log_type     = "SERVICE"
  is_enabled   = true

  configuration {
    compartment_id = local.compartment_id
    source {
      category    = "all"
      resource    = oci_core_subnet.lab.id
      service     = "flowlogs"
      source_type = "OCISERVICE"
    }
  }

  retention_duration = 30

  lifecycle {
    prevent_destroy = true
  }
}

# Object Storage access logs for the only public bucket. The tofu-state
# bucket is deliberately not access-logged here: its accesses are already
# covered by Audit events, and state reads would be pure noise.
# Object Storage only defines the categories "read" and "write" (there is
# no "all" -- it is rejected with 400 Invalid category), so access logging
# needs one log per category.
resource "oci_logging_log" "objectstorage_access_minecraft_read" {
  display_name = "objectstorage-access-minecraft-pack-read"
  log_group_id = oci_logging_log_group.observability.id
  log_type     = "SERVICE"
  is_enabled   = true

  configuration {
    compartment_id = local.compartment_id
    source {
      category    = "read"
      resource    = oci_objectstorage_bucket.minecraft_pack.name
      service     = "objectstorage"
      source_type = "OCISERVICE"
    }
  }

  retention_duration = 30

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_logging_log" "objectstorage_access_minecraft_write" {
  display_name = "objectstorage-access-minecraft-pack-write"
  log_group_id = oci_logging_log_group.observability.id
  log_type     = "SERVICE"
  is_enabled   = true

  configuration {
    compartment_id = local.compartment_id
    source {
      category    = "write"
      resource    = oci_objectstorage_bucket.minecraft_pack.name
      service     = "objectstorage"
      source_type = "OCISERVICE"
    }
  }

  retention_duration = 30

  lifecycle {
    prevent_destroy = true
  }
}
