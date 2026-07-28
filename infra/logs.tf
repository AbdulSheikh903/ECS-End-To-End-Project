# ================================================================================
# ECS Logs
# ================================================================================
resource "aws_cloudwatch_log_group" "it-tools-ecs-task-logs" {
  name              = "/ecs/it-tools-abdulrahman-sheikh"
  retention_in_days = 90

  tags = {
    Name        = "it-tools-ecs-task-logs"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}