# 既存リソースの取り込み（2026-11-23、統一設計 §3/§4-3）。
# state に入った後は no-op。import ID は live 実測値。
locals {
  import_instance = "arn:aws:sso:::instance/ssoins-77589b4873ff1ac8"
  import_admin_ps = "arn:aws:sso:::permissionSet/ssoins-77589b4873ff1ac8/ps-7758b480d2e77efe"
  import_obs_ps   = "arn:aws:sso:::permissionSet/ssoins-77589b4873ff1ac8/ps-775839f68b18e23c"
}

import {
  to = aws_iam_policy.runtime_boundary
  id = "arn:aws:iam::209855137803:policy/dotfiles-observability-runtime-boundary"
}

import {
  to = aws_ssoadmin_permission_set.personal_admin
  id = "${local.import_admin_ps},${local.import_instance}"
}

import {
  to = aws_ssoadmin_managed_policy_attachment.personal_admin
  id = "arn:aws:iam::aws:policy/AdministratorAccess,${local.import_admin_ps},${local.import_instance}"
}

import {
  to = aws_ssoadmin_account_assignment.personal_admin
  id = "07e46a38-f0c1-705c-818d-3b7686e4e066,USER,209855137803,AWS_ACCOUNT,${local.import_admin_ps},${local.import_instance}"
}

import {
  to = aws_ssoadmin_permission_set.observability_terraform
  id = "${local.import_obs_ps},${local.import_instance}"
}

import {
  to = aws_ssoadmin_account_assignment.observability_terraform
  id = "07e46a38-f0c1-705c-818d-3b7686e4e066,USER,209855137803,AWS_ACCOUNT,${local.import_obs_ps},${local.import_instance}"
}
