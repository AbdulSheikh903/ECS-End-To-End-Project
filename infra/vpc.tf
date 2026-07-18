# ================================================================================
# VPC
# ================================================================================
resource "aws_vpc" "it-tools-vpc" {
  cidr_block           = "10.0.0.0/22"
  enable_dns_hostnames = true

  tags = {
    Name        = "it-tools-vpc"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}

# ================================================================================
# Subnets
# ================================================================================
resource "aws_subnet" "it-tools-public-subnet-a" {
  vpc_id                  = aws_vpc.it-tools-vpc.id
  cidr_block              = "10.0.0.0/25"
  availability_zone       = var.zone_a
  map_public_ip_on_launch = true

  tags = {
    Name        = "it-tools-public-subnet-a"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }

}

resource "aws_subnet" "it-tools-public-subnet-b" {
  vpc_id                  = aws_vpc.it-tools-vpc.id
  cidr_block              = "10.0.0.128/25"
  availability_zone       = var.zone_b
  map_public_ip_on_launch = true

  tags = {
    Name        = "it-tools-public-subnet-b"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }

}

resource "aws_subnet" "it-tools-private-subnet-a" {
  vpc_id                  = aws_vpc.it-tools-vpc.id
  cidr_block              = "10.0.1.0/25"
  availability_zone       = var.zone_a
  map_public_ip_on_launch = false

  tags = {
    Name        = "it-tools-private-subnet-a"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }

}

resource "aws_subnet" "it-tools-private-subnet-b" {
  vpc_id                  = aws_vpc.it-tools-vpc.id
  cidr_block              = "10.0.1.128/25"
  availability_zone       = var.zone_b
  map_public_ip_on_launch = false

  tags = {
    Name        = "it-tools-private-subnet-b"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }

}

# ================================================================================
# Gateways
# ================================================================================
resource "aws_internet_gateway" "it-tools-internet-gateway" {
  vpc_id = aws_vpc.it-tools-vpc.id

  tags = {
    Name        = "it-tools-internet-gateway"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}

resource "aws_eip" "it-tools-elastic-ip" {
  domain = "vpc"

  tags = {
    Name        = "it-tools-elastic-ip"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}

resource "aws_nat_gateway" "it-tools-nat-gateway" {
  allocation_id = aws_eip.it-tools-elastic-ip.id
  subnet_id     = aws_subnet.it-tools-public-subnet-a.id

  tags = {
    Name        = "it-tools-nat-gateway"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}

# ================================================================================
# Route Table
# ================================================================================
resource "aws_route_table" "it-tools-public-route-table" {
  vpc_id = aws_vpc.it-tools-vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.it-tools-internet-gateway.id
  }

  tags = {
    Name        = "it-tools-public-route-table"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}

resource "aws_route_table" "it-tools-private-route-table" {
  vpc_id = aws_vpc.it-tools-vpc.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.it-tools-nat-gateway.id
  }

  tags = {
    Name        = "it-tools-private-route-table"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}

# ================================================================================
# Route Table Association
# ================================================================================
resource "aws_route_table_association" "it-tools-route-table-association-public-a" {
  subnet_id      = aws_subnet.it-tools-public-subnet-a.id
  route_table_id = aws_route_table.it-tools-public-route-table.id

}

resource "aws_route_table_association" "it-tools-route-table-association-public-b" {
  subnet_id      = aws_subnet.it-tools-public-subnet-b.id
  route_table_id = aws_route_table.it-tools-public-route-table.id
}

resource "aws_route_table_association" "it-tools-route-table-association-private-a" {
  subnet_id      = aws_subnet.it-tools-private-subnet-a.id
  route_table_id = aws_route_table.it-tools-private-route-table.id
}

resource "aws_route_table_association" "it-tools-route-table-association-private-b" {
  subnet_id      = aws_subnet.it-tools-private-subnet-b.id
  route_table_id = aws_route_table.it-tools-private-route-table.id
}