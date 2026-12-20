# OCI IAM policies. Each statement group is explained in terraform/IAM.md.
# Service-owned PSM policies are imported but their statements are ignored;
# do not edit them in the console or in code.

resource "oci_identity_policy" "tenant_admin" {
  provider       = oci.iam
  compartment_id = var.tenancy_ocid
  name           = "Tenant Admin Policy"
  description    = "Tenant Admin Policy"
  statements     = ["ALLOW GROUP Administrators to manage all-resources IN TENANCY"]

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_identity_policy" "psm_root" {
  provider       = oci.iam
  compartment_id = var.tenancy_ocid
  name           = "PSM-root-policy-compartments"
  description    = "PSM managed compartment root policy"
  statements     = var.psm_root_policy_statements

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [statements]
  }
}

resource "oci_identity_policy" "psm_compartment" {
  provider       = oci.iam
  compartment_id = var.managed_compartment_ocid
  name           = "PSM-mgd-comp-policy"
  description    = "PSM managed compartment policy"
  statements     = var.psm_managed_compartment_policy_statements

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [statements]
  }
}

resource "oci_identity_policy" "backend" {
  provider       = oci.iam
  compartment_id = var.tenancy_ocid
  name           = "opentofu-state-backend"
  description    = "Least-privilege access for the OpenTofu S3 backend bucket"
  statements = [
    "Allow group TerraformStateBackend to read buckets in compartment AlwaysFreeCompaerment",
    "Allow group TerraformStateBackend to manage objects in compartment AlwaysFreeCompaerment where all {target.bucket.name='tofu-state'}",
  ]

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_identity_policy" "infra" {
  provider       = oci.iam
  compartment_id = var.tenancy_ocid
  name           = "terraform-infra"
  description    = "Least-privilege OpenTofu access for the OCI workload"
  statements = [
    "Allow group TerraformInfra to manage virtual-network-family in compartment AlwaysFreeCompaerment",
    "Allow group TerraformInfra to manage instance-family in compartment AlwaysFreeCompaerment",
    "Allow group TerraformInfra to manage volume-family in compartment AlwaysFreeCompaerment",
    "Allow group TerraformInfra to manage dns in compartment AlwaysFreeCompaerment",
    "Allow group TerraformInfra to manage bastion-family in compartment AlwaysFreeCompaerment",
    "Allow group TerraformInfra to manage log-groups in compartment AlwaysFreeCompaerment",
    "Allow group TerraformInfra to manage ons-topics in compartment AlwaysFreeCompaerment",
    "Allow group TerraformInfra to manage ons-subscriptions in compartment AlwaysFreeCompaerment",
    "Allow group TerraformInfra to manage cloudevents-rules in tenancy",
    "Allow group TerraformInfra to manage buckets in compartment AlwaysFreeCompaerment where target.bucket.name = 'oci-nixcloud-minecraft-pack-2026'",
    "Allow group TerraformInfra to manage objects in compartment AlwaysFreeCompaerment where target.bucket.name = 'oci-nixcloud-minecraft-pack-2026'",
    "Allow group TerraformInfra to inspect compartments in tenancy",
  ]

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_identity_policy" "observability_operator" {
  provider       = oci.iam
  compartment_id = var.tenancy_ocid
  name           = "terraform-observability"
  description    = "Least-privilege OCI operator policy for observability resources"
  statements = [
    "Allow group TerraformObservability to manage stream-family in compartment AlwaysFreeCompaerment",
    "Allow group TerraformObservability to manage serviceconnectors in compartment AlwaysFreeCompaerment",
    "Allow group TerraformObservability to read log-content in compartment AlwaysFreeCompaerment",
    "Allow group TerraformObservability to manage users in tenancy where target.user.name = 'dotfiles-observability-alloy'",
    "Allow group TerraformObservability to manage groups in tenancy where target.group.name = 'dotfiles-observability-stream-consumers'",
    "Allow group TerraformObservability to inspect group-memberships in tenancy",
    "Allow group TerraformObservability to inspect dynamic-groups in tenancy",
    "Allow group TerraformObservability to inspect policies in tenancy where target.policy.name = 'dotfiles-observability-logging'",
    "Allow group TerraformObservability to manage apm-domains in compartment Observability",
    "Allow group TerraformObservability to inspect compartments in tenancy",
  ]

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_identity_policy" "iam" {
  provider       = oci.iam
  compartment_id = var.tenancy_ocid
  name           = "terraform-iam"
  description    = "Least-privilege IAM and budget management for the unified OCI Terraform root"
  statements = [
    "Allow group TerraformIam to manage compartments in tenancy",
    "Allow group TerraformIam to manage users in tenancy",
    "Allow group TerraformIam to manage groups in tenancy",
    "Allow group TerraformIam to manage policies in tenancy",
    "Allow group TerraformIam to manage usage-budgets in tenancy",
    "Allow group TerraformIam to manage dynamic-groups in tenancy",
    "Allow group TerraformIam to manage vaults in compartment AlwaysFreeCompaerment",
    "Allow group TerraformIam to manage keys in compartment AlwaysFreeCompaerment",
    "Allow group TerraformIam to manage secrets in compartment AlwaysFreeCompaerment",
  ]

  lifecycle {
    prevent_destroy = true
  }
}
