# ================================================================================
# ALB Security Group
# ================================================================================
resource "aws_security_group" "it-tools-alb-security-group" {
  vpc_id = aws_vpc.it-tools-vpc.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow incoming traffic from port 80 (HTTP) into ALB"
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow incoming traffic from port 443 (HTTPS) into ALB"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outgoing traffic from ALB"
  }

  tags = {
    Name        = "it-tools-alb-security-group"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}


# ================================================================================
# ECS Security Group
# ================================================================================
resource "aws_security_group" "it-tools-ecs-security-group" {
  vpc_id = aws_vpc.it-tools-vpc.id

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.it-tools-alb-security-group.id]
    description     = "Allow incoming ALB traffic from port 80 (HTTP) into ECS Task"
  }


  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outgoing traffic from ECS Tasks"

  }

  tags = {
    Name        = "it-tools-ecs-security-group"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}