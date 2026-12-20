# Runtime permissions boundary for the observability Alloy IAM user.
# The boundary is owned by this home root so the workload operator
# (observability/aws) cannot widen it. See terraform/IAM.md.

resource "aws_iam_policy" "runtime_boundary" {
  name        = "dotfiles-observability-runtime-boundary"
  description = "Maximum CloudWatch Logs access for Alloy, limited to slash-prefixed log groups"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "DiscoverLogGroups"
        Effect   = "Allow"
        Action   = "logs:DescribeLogGroups"
        Resource = "*"
      },
      {
        Sid    = "ReadSlashPrefixedLogGroups"
        Effect = "Allow"
        Action = [
          "logs:DescribeLogStreams",
          "logs:FilterLogEvents",
        ]
        Resource = "arn:aws:logs:${var.region}:${var.account_id}:log-group:/*:*"
      },
    ]
  })

  lifecycle {
    prevent_destroy = true
  }
}
