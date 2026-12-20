# OCI identity objects: compartments, users, groups and memberships.
# Policy statements live in iam_policies.tf; instance-principal access lives
# in iam_runtime.tf. See terraform/IAM.md for the authority matrix.

resource "oci_identity_compartment" "always_free" {
  compartment_id = var.tenancy_ocid
  name           = "AlwaysFreeCompaerment"
  description    = "Always Free"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_identity_compartment" "observability" {
  compartment_id = var.tenancy_ocid
  name           = "Observability"
  description    = "Dedicated compartment for observability ingestion and provider resources."

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_identity_user" "existing" {
  compartment_id = var.tenancy_ocid
  name           = "user@example.com"
  description    = "Imported existing OCI user"
  email          = "user@example.com"

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [description]
  }
}

resource "oci_identity_group" "administrators" {
  compartment_id = var.tenancy_ocid
  name           = "Administrators"
  description    = "Imported existing group"

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [description]
  }
}

resource "oci_identity_group" "all_domain_users" {
  compartment_id = var.tenancy_ocid
  name           = "All Domain Users"
  description    = "Imported existing group"

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [description]
  }
}

resource "oci_identity_group" "backend" {
  compartment_id = var.tenancy_ocid
  name           = "TerraformStateBackend"
  description    = "OpenTofu Object Storage backend access"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_identity_user" "backend" {
  compartment_id = var.tenancy_ocid
  name           = "terraform-backend"
  description    = "OpenTofu Object Storage backend user"
  email          = "terraform-backend@example.com"

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [description]
  }
}

resource "oci_identity_group" "infra" {
  compartment_id = var.tenancy_ocid
  name           = "TerraformInfra"
  description    = "Least-privilege OpenTofu access for the OCI workload"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_identity_user" "infra" {
  compartment_id = var.tenancy_ocid
  name           = "terraform-infra"
  description    = "OpenTofu workload infrastructure user"
  email          = "terraform-infra@example.com"

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [description]
  }
}

resource "oci_identity_user_group_membership" "infra" {
  group_id = oci_identity_group.infra.id
  user_id  = oci_identity_user.infra.id

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_identity_group" "observability" {
  compartment_id = var.tenancy_ocid
  name           = "TerraformObservability"
  description    = "OpenTofu operator for the observability Streaming and Connector Hub root"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_identity_user" "observability" {
  compartment_id = var.tenancy_ocid
  name           = "terraform-observability"
  description    = "OpenTofu operator for the observability Streaming and Connector Hub root"
  email          = "terraform-observability@example.com"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_identity_user_group_membership" "observability" {
  group_id = oci_identity_group.observability.id
  user_id  = oci_identity_user.observability.id

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_identity_group" "iam" {
  compartment_id = var.tenancy_ocid
  name           = "TerraformIam"
  description    = "OpenTofu IAM/budget operator for the oci-iam root"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_identity_user" "iam" {
  compartment_id = var.tenancy_ocid
  name           = "terraform-iam"
  description    = "OpenTofu IAM/budget operator for the oci-iam root"
  email          = "terraform-iam@example.com"

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [description]
  }
}

resource "oci_identity_user_group_membership" "iam" {
  group_id = oci_identity_group.iam.id
  user_id  = oci_identity_user.iam.id

  lifecycle {
    prevent_destroy = true
  }
}
