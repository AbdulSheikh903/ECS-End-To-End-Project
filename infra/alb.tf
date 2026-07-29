# ================================================================================
# ALB
# ================================================================================
resource "aws_lb" "it-tools-alb" {
  load_balancer_type = "application"
  internal           = false
  subnets            = [aws_subnet.it-tools-public-subnet-a.id, aws_subnet.it-tools-public-subnet-b.id]
  security_groups    = [aws_security_group.it-tools-alb-security-group.id]


  tags = {
    Name        = "it-tools-alb"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}

# ================================================================================
# ALB Target Group
# ================================================================================
resource "aws_lb_target_group" "it-tools-alb-target-group" {
  name        = "it-tools-alb-target-group"
  vpc_id      = aws_vpc.it-tools-vpc.id
  target_type = "ip"
  port        = 80
  protocol    = "HTTP"

  health_check {
    enabled             = true
    path                = "/"
    healthy_threshold   = 3
    unhealthy_threshold = 2
    interval            = 30
    timeout             = 5
  }

  tags = {
    Name        = "it-tools-alb-target-group"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}

# ================================================================================
# ALB Listener
# ================================================================================
resource "aws_lb_listener" "it-tools-alb-listener" {
  load_balancer_arn = aws_lb.it-tools-alb.arn
  port              = 80
  protocol          = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.it-tools-alb-target-group.arn
  }

  tags = {
    Name        = "it-tools-alb-listener"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}