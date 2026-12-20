# These resources moved to the oci-iam root. The non-destructive removed
# blocks prevent the workload root from destroying them before their state is
# migrated.
#
# Before the first post-migration plan/apply of this root, remove every moved
# resource that still exists with `./terraform/tofu.sh <root> state rm`.
# OpenTofu refreshes removed resources before forgetting them, but the old
# provider alias or permissions may no longer exist in this root. These blocks
# are a non-destructive guard, not an automatic state migration.

removed {
  from = oci_identity_compartment.always_free

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_compartment.observability

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_user.existing

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_group.administrators

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_group.all_domain_users

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_group.backend

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_user.backend

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_group.infra

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_user.infra

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_user_group_membership.infra

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_group.observability

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_user.observability

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_user_group_membership.observability

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_group.iam

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_user.iam

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_user_group_membership.iam

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_policy.tenant_admin

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_policy.psm_root

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_policy.psm_compartment

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_policy.backend

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_policy.infra

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_policy.observability_operator

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_policy.iam

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_dynamic_group.compose_runtime

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_policy.compose_runtime_secrets

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_policy.instance_monitoring

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_policy.instance_observability_read

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_kms_vault.compose_secrets

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_kms_key.compose_secrets

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_vault_secret.spike_test

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_budget_budget.main

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_budget_alert_rule.main

  lifecycle {
    destroy = false
  }
}

removed {
  from = oci_identity_policy.events_delivery

  lifecycle {
    destroy = false
  }
}
