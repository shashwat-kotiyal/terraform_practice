# Create Elastic IP for NAT Gateway
/*
  This NAT Gateway provides outbound
  internet connectivity to EC2 instances
  deployed inside private app subnets.
*/
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "three-tier-nat-eip"
  }
}

// Create NAT Gateway in Public Subnet
resource "aws_nat_gateway" "main" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public_1.id

  # Ensure Internet Gateway exists first
  depends_on = [aws_internet_gateway.main]

  tags = {
    Name = "three-tier-nat"
  }
}