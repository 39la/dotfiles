provider "oci" {
  config_file_profile = "TERRAFORM_INFRA"
  region              = var.region
}

# IAM と budget 専用の operator (terraform-iam)。
# 普段使い Admin (DEFAULT) は Terraform では使わない。
# 資格情報は ~/.config/dotfiles-terraform/oci-iam.env から TF_VAR_iam_* で渡す
# (observability/oci の operator と同じ方式)。
provider "oci" {
  alias                = "iam"
  auth                 = "APIKey"
  tenancy_ocid         = var.tenancy_ocid
  user_ocid            = var.iam_user_ocid
  fingerprint          = var.iam_fingerprint
  private_key_path     = var.iam_private_key_path
  private_key_password = var.iam_private_key_password
  region               = var.region
}
