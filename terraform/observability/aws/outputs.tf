output "runtime_user_name" {
  description = "IAM user consumed by Alloy."
  value       = aws_iam_user.runtime.name
}

output "runtime_access_key_id" {
  description = "AWS access key ID for the Alloy runtime secret."
  value       = aws_iam_access_key.runtime.id
  sensitive   = true
}

output "runtime_secret_access_key" {
  description = "AWS secret access key for the Alloy runtime secret; store only in ragenix."
  value       = aws_iam_access_key.runtime.secret
  sensitive   = true
}
