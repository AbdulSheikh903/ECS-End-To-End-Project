# ================================================================================
# OIDC Provider
# ================================================================================
resource "aws_iam_openid_connect_provider" "it-tools-github-oidc" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]

  tags = {
    Name        = "it-tools-github-oidc"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}

# This tells AWS "I trust identity tokens issued by GitHub." On its own this
# doesn't let any specific repo do anything yet, it just registers GitHub as
# a legit source of identity tokens. The actual "only MY repo" restriction
# lives on the IAM role below, not here.
#
# thumbprint_list is deliberately left out. AWS stopped actually checking it
# back in 2023, it now validates GitHub's cert against its own trusted CA
# list instead. Older Terraform provider versions still demanded the field
# even though AWS ignored it, but our provider version (~> 6.0) treats it
# as properly optional, confirmed this validates fine without it.

# ================================================================================
# IAM Role
# ================================================================================
resource "aws_iam_role" "it-tools-github-actions-role" {
  name = "it-tools-github-actions-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRoleWithWebIdentity"
        Effect = "Allow"
        Principal = {
          Federated = aws_iam_openid_connect_provider.it-tools-github-oidc.arn
        }
        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
            "token.actions.githubusercontent.com:sub" = "repo:AbdulSheikh903/ECS-End-To-End-Project:ref:refs/heads/main"
          }
        }
      }


    ]

  })

  tags = {
    Name        = "it-tools-github-actions-role"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}

# This is the actual role that the pipeline logs in as. No permissions live here,
# and so this block basically says "who's allowed to assume this role." What it can
# actually do once assumed is a separate policy, attached further down.
#
# Two layers of trust stacked together:
#   1. Federated principal -> only tokens signed by the OIDC provider above
#      (basically genuinely issued by GitHub) are even considered.
#   2. Condition block -> narrows that down further to ONE specific repo,
#      on ONE specific branch (main). Without this, any GitHub
#      repo in the world could assume this role, since GitHub as an issuer
#      is trusted generally by the OIDC provider resource above.
#
# aud = "sts.amazonaws.com" confirms the token was actually meant for AWS.
# sub = confirms it's genuinely a run of MY repo, MY main branch, nothing else.
# Locked to main on purpose, matches the plan for the PR-scan pipeline having
# zero AWS permissions anyway, so feature branches never need to assume this.




# ================================================================================
# IAM Policy
# ================================================================================
resource "aws_iam_policy" "it-tools-github-actions-policy" {
  name = "it-tools-github-actions-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken",
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecs:RegisterTaskDefinition",
          "ecs:DescribeTaskDefinition",
          "ecs:UpdateService",
          "ecs:DescribeServices",
          "ecs:DescribeTasks"
        ]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = "arn:aws:iam::${var.aws_account_id}:role/it-tools-abdulrahman-sheikh-ecs-execution-role"
      }
    ]
  })

  tags = {
    Name        = "it-tools-github-actions-policy"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}

resource "aws_iam_role_policy_attachment" "it-tools-github-actions-policy-attachment" {
  role       = aws_iam_role.it-tools-github-actions-role.name
  policy_arn = aws_iam_policy.it-tools-github-actions-policy.arn
}
