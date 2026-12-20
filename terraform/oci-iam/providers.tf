provider "oci" {
  auth                 = "APIKey"
  tenancy_ocid         = var.tenancy_ocid
  user_ocid            = var.iam_user_ocid
  fingerprint          = var.iam_fingerprint
  private_key_path     = var.iam_private_key_path
  private_key_password = var.iam_private_key_password
  region               = var.region
}
