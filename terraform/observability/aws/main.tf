resource "aws_iam_user" "runtime" {
  name                 = var.runtime_user_name
  permissions_boundary = var.runtime_permissions_boundary_arn

  tags = {
    ManagedBy = "opentofu"
    Purpose   = "observability-cloudwatch-reader"
  }

  lifecycle {
    prevent_destroy = true
  }
}

data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

resource "aws_iam_policy" "cloudwatch_read" {
  name        = var.policy_name
  description = "Read-only CloudWatch Logs permissions for the single Alloy observability runtime."
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "DiscoverLogGroups"
        Effect   = "Allow"
        Action   = ["logs:DescribeLogGroups"]
        Resource = "*"
      },
      {
        Sid    = "ReadConfiguredLogGroups"
        Effect = "Allow"
        Action = [
          "logs:DescribeLogStreams",
          "logs:FilterLogEvents",
        ]
        Resource = "arn:${data.aws_partition.current.partition}:logs:${var.region}:${data.aws_caller_identity.current.account_id}:log-group:${var.log_group_prefix}*:*"
      },
    ]
  })

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_iam_user_policy_attachment" "runtime" {
  user       = aws_iam_user.runtime.name
  policy_arn = aws_iam_policy.cloudwatch_read.arn
}

resource "aws_iam_access_key" "runtime" {
  user = aws_iam_user.runtime.name

  lifecycle {
    prevent_destroy = true
  }
}
