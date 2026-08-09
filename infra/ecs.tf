# ================================================================================
# ECS Cluster
# ================================================================================
resource "aws_ecs_cluster" "it-tools-fargate-cluster" {
  name = "it-tools-fargate-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = {
    Name        = "it-tools-fargate-cluster"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}

# ================================================================================
# ECS Task Definition
# ================================================================================
resource "aws_ecs_task_definition" "it-tools-fargate-task-definition" {
  family                   = "it-tools"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = aws_iam_role.it-tools-execution-role.arn


  container_definitions = jsonencode([
    {
      name      = "it-tools-container"
      image     = "575005867364.dkr.ecr.eu-west-2.amazonaws.com/it-tools:latest"
      essential = true

      # Bootstrap value for the image only. Real deployments always come from the CI/CD
      # pipeline, which tags images with the actual commit SHA and updates
      # this field directly in AWS. lifecycle.ignore_changes below stops
      # Terraform from ever reverting that. This :latest tag only exists
      # briefly, right after infra/ is first applied, before the pipeline's
      # next run supersedes it.

      portMappings = [
        {
          containerPort = 80
          protocol      = "tcp"
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.it-tools-ecs-task-logs.name
          "awslogs-region"        = var.region
          "awslogs-stream-prefix" = "ecs"

        }
      }
    }
  ])

  tags = {
    Name        = "it-tools-fargate-task-definition"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}

# ================================================================================
# ECS Service
# ================================================================================
resource "aws_ecs_service" "it-tools-fargate-service" {
  name                              = "it-tools-fargate-service"
  cluster                           = aws_ecs_cluster.it-tools-fargate-cluster.id
  desired_count                     = 1
  launch_type                       = "FARGATE"
  task_definition                   = aws_ecs_task_definition.it-tools-fargate-task-definition.arn
  health_check_grace_period_seconds = 60
  depends_on                        = [aws_lb_listener.it-tools-alb-https-listener]

  network_configuration {
    assign_public_ip = false
    subnets          = [aws_subnet.it-tools-private-subnet-a.id, aws_subnet.it-tools-private-subnet-b.id]
    security_groups  = [aws_security_group.it-tools-ecs-security-group.id]
  }

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.it-tools-alb-target-group.arn
    container_name   = "it-tools-container"
    container_port   = 80
  }

  lifecycle {
    ignore_changes = [task_definition, desired_count]
  }

  tags = {
    Name        = "it-tools-fargate-service"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }

}

