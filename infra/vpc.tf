# ================================================================================
# VPC
# ================================================================================
resource "aws_vpc" "it-tools-vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
}

# ================================================================================
# Subnets
# ================================================================================
resource "aws_subnet" "it-tools-public-subnet-a" {
  vpc_id                  = aws_vpc.it-tools-vpc.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "eu-west-2a"
  map_public_ip_on_launch = true

}

resource "aws_subnet" "it-tools-public-subnet-b" {
  vpc_id                  = aws_vpc.it-tools-vpc.id
  cidr_block              = "10.0.2.0/24"
  availability_zone       = "eu-west-2b"
  map_public_ip_on_launch = true

}

resource "aws_subnet" "it-tools-private-subnet-a" {
  vpc_id                  = aws_vpc.it-tools-vpc.id
  cidr_block              = "10.0.3.0/24"
  availability_zone       = "eu-west-2a"
  map_public_ip_on_launch = false

}

resource "aws_subnet" "it-tools-private-subnet-b" {
  vpc_id                  = aws_vpc.it-tools-vpc.id
  cidr_block              = "10.0.4.0/24"
  availability_zone       = "eu-west-2b"
  map_public_ip_on_launch = false

}

# ================================================================================
# Gateways
# ================================================================================
resource "aws_internet_gateway" "it-tools-internet-gateway" {
  vpc_id = aws_vpc.it-tools-vpc.id
}

resource "aws_eip" "it-tools-elastic-ip" {
  domain = "vpc"
}

resource "aws_nat_gateway" "it-tools-nat-gateway" {
  allocation_id = aws_eip.it-tools-elastic-ip.id
  subnet_id     = aws_subnet.it-tools-public-subnet-a.id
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

}

resource "aws_route_table" "it-tools-private-route-table" {
  vpc_id = aws_vpc.it-tools-vpc.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.it-tools-nat-gateway.id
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