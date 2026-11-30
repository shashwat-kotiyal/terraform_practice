# ============================================================
# DATABASE SUBNET GROUP
# ============================================================
# Purpose:
#   - Define which private subnets RDS can use.
#   - Include subnets from two Availability Zones.
#   - Keep database networking separate from app networking.
# ============================================================

resource "aws_db_subnet_group" "main" {

  # DB subnet group name
  name = "three-tier-db-subnet-group"

  # Existing private DB subnets in separate AZs
  subnet_ids = [
    aws_subnet.private_db_1.id,
    aws_subnet.private_db_2.id
  ]

  tags = {
    Name        = "three-tier-db-subnet-group"
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}


# ============================================================
# RDS POSTGRESQL DATABASE INSTANCE
# ============================================================
# Purpose:
# - Create PostgreSQL database in private DB subnets
# - Allow connections from Application Security Group
# - Keep database inaccessible directly from the Internet
# ============================================================

resource "aws_db_instance" "postgres" {

  # Unique RDS database instance identifier
  identifier = "three-tier-postgres"

  # Database engine
  engine = "postgres"

  # Small instance for learning
  instance_class = "db.t3.micro"

  # Database storage
  allocated_storage = 20
  storage_type       = "gp3"
  storage_encrypted  = true

  # Initial database name and admin username
  db_name  = "appdb"
  username = "appadmin"

  # AWS manages password in Secrets Manager
  manage_master_user_password = true

  # PostgreSQL default port
  port = 5432

  # Reference existing Database Subnet Group
  db_subnet_group_name = aws_db_subnet_group.main.name

  # Reference existing Database Security Group
  vpc_security_group_ids = [
    aws_security_group.db.id
  ]

  # Database must remain private
  publicly_accessible = false

  # Single-AZ configuration for learning
  multi_az = false

  # Keep one day of automated backups
  backup_retention_period = 1

  # Lab-only deletion settings
  deletion_protection = false
  skip_final_snapshot = true

  tags = {
    Name        = "three-tier-postgres"
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}
