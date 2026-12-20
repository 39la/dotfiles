resource "oci_core_boot_volume" "main" {
  availability_domain = var.availability_domain
  compartment_id      = local.compartment_id
  display_name        = "Always Free: Arm (Boot Volume)"
  size_in_gbs         = 47

  source_details {
    id   = var.boot_volume_ocid
    type = "bootVolume"
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [source_details]
  }
}

resource "oci_core_volume" "data" {
  availability_domain = var.availability_domain
  compartment_id      = local.compartment_id
  display_name        = "nixcloud-storage"
  size_in_gbs         = 150

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_volume_attachment" "data" {
  attachment_type = "paravirtualized"
  instance_id     = oci_core_instance.main.id
  volume_id       = oci_core_volume.data.id

  lifecycle {
    prevent_destroy = true
  }
}

data "oci_objectstorage_namespace" "current" {}

# Minecraft pack distribution bucket (created outside Terraform,
# adopted 2026-11-23). The TerraformInfra policy grants buckets/objects
# management scoped to this bucket name only.
resource "oci_objectstorage_bucket" "minecraft_pack" {
  compartment_id = local.compartment_id
  namespace      = data.oci_objectstorage_namespace.current.namespace
  name           = "oci-nixcloud-minecraft-pack-2026"
  access_type    = "ObjectRead"
  versioning     = "Enabled"
  storage_tier   = "Standard"

  lifecycle {
    prevent_destroy = true
  }
}

# User-defined backup policies sized to stay inside the Always Free
# allotment of 5 volume backups total (boot + block combined):
# data keeps at most 3 (weekly full, 21-day retention), boot at most 2
# (monthly full, 31-day retention). Oracle-defined Bronze/Silver/Gold
# retentions would exceed the free count, so they are not used.
# FULL-only schedules: every incremental would also count as a backup.

resource "oci_core_volume_backup_policy" "data_free" {
  compartment_id = local.compartment_id
  display_name   = "free-tier-data-weekly"

  schedules {
    backup_type       = "FULL"
    period            = "ONE_WEEK"
    day_of_week       = "SUNDAY"
    hour_of_day       = 3
    time_zone         = "UTC"
    retention_seconds = 1814400 # 21 days
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_volume_backup_policy_assignment" "data_free" {
  asset_id  = oci_core_volume.data.id
  policy_id = oci_core_volume_backup_policy.data_free.id

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_volume_backup_policy" "boot_free" {
  compartment_id = local.compartment_id
  display_name   = "free-tier-boot-monthly"

  schedules {
    backup_type       = "FULL"
    period            = "ONE_MONTH"
    day_of_month      = 1
    hour_of_day       = 4
    time_zone         = "UTC"
    retention_seconds = 2678400 # 31 days
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_volume_backup_policy_assignment" "boot_free" {
  asset_id  = oci_core_boot_volume.main.id
  policy_id = oci_core_volume_backup_policy.boot_free.id

  lifecycle {
    prevent_destroy = true
  }
}
