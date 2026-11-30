resource "aws_security_group" "alb" {
  name        = "three-tier-alb-sg"
  description = "Allow HTTP access to ALB"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "Allow HTTP from Internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "three-tier-alb-sg"
  }
}


# ============================================================
# APPLICATION SECURITY GROUP (APP-SG)
# ============================================================
# Purpose:
#   - Protect EC2 application servers running in private subnets.
#   - Allow incoming HTTP traffic only from the ALB Security Group.
#   - Allow outbound traffic for package downloads, API calls,
#     and database connections (subject to routing and destination rules).
#
# Traffic Flow:
#   Internet -> ALB (Port 80) -> EC2 Application (Port 80)
# ============================================================

resource "aws_security_group" "app" {

  # Security Group name in AWS
  name = "three-tier-app-sg"

  # Description of this Security Group
  description = "Allow HTTP traffic from ALB only"

  # Attach Security Group to our existing VPC
  vpc_id = aws_vpc.main.id

  # ----------------------------------------------------------
  # INBOUND RULE (INGRESS)
  # ----------------------------------------------------------
  # Allow HTTP traffic on TCP port 80.
  # Only resources associated with the ALB Security Group
  # can initiate connections to the application on port 80.
  #
  # We reference the ALB Security Group ID instead of
  # allowing traffic from all IP addresses (0.0.0.0/0).
  # ----------------------------------------------------------

  ingress {
    description = "Allow HTTP from ALB"

    # Application listening port
    from_port = 80
    to_port   = 80

    # TCP protocol for HTTP
    protocol = "tcp"

    # Allow incoming traffic from ALB-SG
    security_groups = [aws_security_group.alb.id]
  }

  # ----------------------------------------------------------
  # OUTBOUND RULE (EGRESS)
  # ----------------------------------------------------------
  # Allow outbound traffic using all protocols and ports.
  #
  # Examples:
  #   - EC2 -> PostgreSQL RDS on port 5432
  #   - EC2 -> Internet via NAT Gateway for package downloads
  #   - EC2 -> External APIs over HTTPS port 443
  #
  # Note:
  #   Security Group rules do not create network routes.
  #   Actual connectivity also depends on route tables
  #   and the destination Security Group.
  # ----------------------------------------------------------

  egress {
    description = "Allow all outbound traffic"

    # Ports 0-0 with protocol -1 means all ports/protocols
    from_port = 0
    to_port   = 0
    protocol  = "-1"

    # Allow outbound traffic to any IPv4 destination
    cidr_blocks = ["0.0.0.0/0"]
  }

  # ----------------------------------------------------------
  # RESOURCE TAGS
  # ----------------------------------------------------------
  # Tags help identify and organize AWS resources.
  # ----------------------------------------------------------

  tags = {
    Name        = "three-tier-app-sg"
    Environment = "dev"
    Tier        = "application"
    ManagedBy   = "Terraform"
  }
}



# ============================================================
# DATABASE SECURITY GROUP (DB-SG)
# ============================================================
# Purpose:
#   - Protect PostgreSQL RDS database.
#   - Allow incoming connections only from application servers.
#   - Block direct database access from the Internet.
#
# Traffic Flow:
#   EC2 Application -> PostgreSQL RDS (TCP 5432)
# ============================================================

resource "aws_security_group" "db" {

  # Security Group name
  name = "three-tier-db-sg"

  # Description
  description = "Allow PostgreSQL access from App SG only"

  # Associate this Security Group with existing VPC
  vpc_id = aws_vpc.main.id

  # ----------------------------------------------------------
  # INBOUND RULE
  # ----------------------------------------------------------
  # Allow PostgreSQL connections on TCP port 5432.
  # Only resources associated with APP-SG are permitted.
  # ----------------------------------------------------------

  ingress {
    description = "Allow PostgreSQL from App SG"

    from_port = 5432
    to_port   = 5432
    protocol  = "tcp"

    security_groups = [aws_security_group.app.id]
  }

  # ----------------------------------------------------------
  # OUTBOUND RULE
  # ----------------------------------------------------------
  # No explicit outbound rules.
  # RDS does not need to initiate outbound connections for
  # our basic application workflow.
  #
  # Security Groups are stateful, so response traffic for
  # allowed inbound connections is automatically permitted.
  # ----------------------------------------------------------

  # ----------------------------------------------------------
  # TAGS
  # ----------------------------------------------------------

  tags = {
    Name        = "three-tier-db-sg"
    Environment = "dev"
    Tier        = "database"
    ManagedBy   = "Terraform"
  }
}