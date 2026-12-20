provider "oci" {
  auth                 = "APIKey"
  fingerprint          = var.operator_fingerprint
  private_key_password = var.operator_private_key_password
  private_key_path     = var.operator_private_key_path
  region               = var.region
  tenancy_ocid         = var.tenancy_ocid
  user_ocid            = var.operator_user_ocid
}
