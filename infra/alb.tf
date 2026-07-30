# ================================================================================
# /dns ACM Certificate arn
# ================================================================================
data "terraform_remote_state" "dns" {
  backend = "s3"

  config = {
    bucket = "it-tools-bootstrap-bucket-abdulrahman-sheikh"
    key    = "it-tools/dns/terraform.tfstate"
    region = "eu-west-2"
  }
}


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
# ALB Listener (Port 443 - HTTPS)
# ================================================================================
resource "aws_lb_listener" "it-tools-alb-https-listener" {
  load_balancer_arn = aws_lb.it-tools-alb.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = data.terraform_remote_state.dns.outputs.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.it-tools-alb-target-group.arn
  }

  tags = {
    Name        = "it-tools-alb-https-listener"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}

# ================================================================================
# ALB Listener (Port 80 - HTTP)
# ================================================================================
resource "aws_lb_listener" "it-tools-alb-http-listener" {
  load_balancer_arn = aws_lb.it-tools-alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"
    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }

  tags = {
    Name        = "it-tools-alb-http-listener"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}