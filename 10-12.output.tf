# ============================================================
# TERRAFORM OUTPUTS
# ============================================================
# Purpose:
#   - Display ALB DNS after successful deployment.
#   - Help test the application using a browser or curl.
# ============================================================

output "alb_dns_name" {
  description = "DNS name of the public Application Load Balancer"
  value       = aws_lb.app.dns_name
}

output "alb_url" {
  description = "HTTP URL to access the three-tier application"
  value       = "http://${aws_lb.app.dns_name}"
}

# ============================================================
# DATABASE OUTPUTS
# ============================================================

# RDS hostname and port for application connectivity

output "rds_endpoint" {
  description = "PostgreSQL RDS endpoint"
  value       = aws_db_instance.postgres.endpoint
}

# Database port
output "rds_port" {
  description = "PostgreSQL port"
  value       = aws_db_instance.postgres.port
}

# Secrets Manager ARN containing master credentials
# ARN is a reference, not the password itself.

output "rds_master_secret_arn" {
  description = "ARN of AWS-managed RDS master secret"
  value       = aws_db_instance.postgres.master_user_secret[0].secret_arn
}