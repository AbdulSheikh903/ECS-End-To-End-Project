# ================================================================================
# IAM ECS Task Execution Role
# ================================================================================
resource "aws_iam_role" "it-tools-execution-role" {
  name = "it-tools-abdulrahman-sheikh-ecs-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }

      }
    ]

  })
}

resource "aws_iam_role_policy_attachment" "it-tools-execution-policy" {
  role       = aws_iam_role.it-tools-execution-role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"

}
