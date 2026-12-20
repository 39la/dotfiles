# AWS IAM Identity Center: permission sets and account assignments.
# This home root owns the SSO layer; workload roots only attach the runtime
# boundary. See terraform/IAM.md for the authority matrix.

locals {
  instance_arn    = tolist(data.aws_ssoadmin_instances.this.arns)[0]
  identity_store  = tolist(data.aws_ssoadmin_instances.this.identity_store_ids)[0]
  account_id      = var.account_id
  principal_id    = var.admin_principal_id
  dotfiles_users  = "arn:aws:iam::${var.account_id}:user/dotfiles-*"
  dotfiles_policy = "arn:aws:iam::${var.account_id}:policy/dotfiles-*"
}

data "aws_ssoadmin_instances" "this" {}

# --- S1 daily admin ---
resource "aws_ssoadmin_permission_set" "personal_admin" {
  name             = "PersonalAdmin"
  description      = "Personal administrator; break-glass is the AWS root user"
  instance_arn     = local.instance_arn
  session_duration = "PT1H"

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_ssoadmin_managed_policy_attachment" "personal_admin" {
  instance_arn       = local.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.personal_admin.arn
  managed_policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_ssoadmin_account_assignment" "personal_admin" {
  instance_arn       = local.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.personal_admin.arn
  principal_id       = local.principal_id
  principal_type     = "USER"
  target_id          = local.account_id
  target_type        = "AWS_ACCOUNT"
}

# --- S3 observability workload operator slot ---
# IAM management is split into S2 (DotfilesIamTerraform). This set is kept as
# the assignment slot for a future workload operator; it currently carries no
# inline policy and therefore no permissions.
resource "aws_ssoadmin_permission_set" "observability_terraform" {
  name             = "ObservabilityTerraform"
  description      = "Terraform operator for dotfiles-observability-alloy IAM resources"
  instance_arn     = local.instance_arn
  session_duration = "PT1H"

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_ssoadmin_account_assignment" "observability_terraform" {
  instance_arn       = local.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.observability_terraform.arn
  principal_id       = local.principal_id
  principal_type     = "USER"
  target_id          = local.account_id
  target_type        = "AWS_ACCOUNT"
}

# --- S2 IAM-only operator ---
# Manages dotfiles-* IAM users / policies only. Workload resources are out of
# scope, and the boundary policy itself cannot be created or versioned here
# (only attached). See the DenyBoundaryPolicyChanges statement.
resource "aws_ssoadmin_permission_set" "iam_terraform" {
  name             = "DotfilesIamTerraform"
  description      = "IAM-only Terraform operator for dotfiles-* IAM users, policies and boundaries"
  instance_arn     = local.instance_arn
  session_duration = "PT1H"

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_ssoadmin_permission_set_inline_policy" "iam_terraform" {
  instance_arn       = local.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.iam_terraform.arn
  inline_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "IdentifyCaller"
        Effect   = "Allow"
        Action   = "sts:GetCallerIdentity"
        Resource = "*"
      },
      {
        Sid      = "CreateBoundedDotfilesUsers"
        Effect   = "Allow"
        Action   = "iam:CreateUser"
        Resource = local.dotfiles_users
        Condition = {
          StringLike = {
            "iam:PermissionsBoundary" = local.dotfiles_policy
          }
        }
      },
      {
        Sid    = "ManageDotfilesUsers"
        Effect = "Allow"
        Action = [
          "iam:GetUser",
          "iam:UpdateUser",
          "iam:DeleteUser",
          "iam:TagUser",
          "iam:UntagUser",
          "iam:ListUserTags",
          "iam:ListAccessKeys",
          "iam:CreateAccessKey",
          "iam:UpdateAccessKey",
          "iam:DeleteAccessKey",
          "iam:GetAccessKeyLastUsed",
          "iam:ListAttachedUserPolicies",
        ]
        Resource = local.dotfiles_users
      },
      {
        Sid    = "AttachDotfilesPolicies"
        Effect = "Allow"
        Action = [
          "iam:AttachUserPolicy",
          "iam:DetachUserPolicy",
        ]
        Resource = [
          local.dotfiles_users,
          local.dotfiles_policy,
        ]
      },
      {
        Sid      = "KeepDotfilesUsersBounded"
        Effect   = "Allow"
        Action   = "iam:PutUserPermissionsBoundary"
        Resource = local.dotfiles_users
        Condition = {
          StringLike = {
            "iam:PermissionsBoundary" = local.dotfiles_policy
          }
        }
      },
      {
        Sid      = "RemoveDotfilesUserBoundary"
        Effect   = "Allow"
        Action   = "iam:DeleteUserPermissionsBoundary"
        Resource = local.dotfiles_users
      },
      {
        Sid    = "ManageDotfilesPolicies"
        Effect = "Allow"
        Action = [
          "iam:CreatePolicy",
          "iam:GetPolicy",
          "iam:GetPolicyVersion",
          "iam:CreatePolicyVersion",
          "iam:DeletePolicyVersion",
          "iam:DeletePolicy",
          "iam:ListPolicyVersions",
          "iam:ListPolicyTags",
          "iam:TagPolicy",
          "iam:UntagPolicy",
        ]
        Resource = local.dotfiles_policy
      },
      {
        Sid    = "DenyBoundaryPolicyChanges"
        Effect = "Deny"
        Action = [
          "iam:CreatePolicy",
          "iam:CreatePolicyVersion",
          "iam:DeletePolicyVersion",
          "iam:DeletePolicy",
        ]
        Resource = "arn:aws:iam::${var.account_id}:policy/*boundary*"
      },
    ]
  })
}

resource "aws_ssoadmin_account_assignment" "iam_terraform" {
  instance_arn       = local.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.iam_terraform.arn
  principal_id       = local.principal_id
  principal_type     = "USER"
  target_id          = local.account_id
  target_type        = "AWS_ACCOUNT"
}
