output "instance_arn" {
  description = "IAM Identity Center instance ARN."
  value       = local.instance_arn
}

output "identity_store_id" {
  description = "Identity Store id."
  value       = local.identity_store
}

output "permission_set_arns" {
  description = "Permission set ARNs owned by this home root."
  value = {
    personal_admin          = aws_ssoadmin_permission_set.personal_admin.arn
    observability_terraform = aws_ssoadmin_permission_set.observability_terraform.arn
    iam_terraform           = aws_ssoadmin_permission_set.iam_terraform.arn
  }
}

output "runtime_boundary_arn" {
  description = "ARN of the observability runtime permissions boundary policy."
  value       = aws_iam_policy.runtime_boundary.arn
}
