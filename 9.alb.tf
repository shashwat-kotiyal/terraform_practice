# ============================================================
# APPLICATION LOAD BALANCER (ALB) - PRESENTATION TIER
# ============================================================
# Purpose:
#   - Receive HTTP requests from Internet users.
#   - Distribute requests across private EC2 applications.
#   - Deploy ALB across two public subnets in different AZs.
# ============================================================

resource "aws_lb" "app" {

  # Name of the Application Load Balancer
  name = "three-tier-alb"

  # false = Internet-facing ALB
  # true  = Internal ALB
  internal = false

  # Type of Load Balancer
  load_balancer_type = "application"

  # Attach existing ALB Security Group
  # ALB-SG allows inbound HTTP on port 80
  security_groups = [
    aws_security_group.alb.id
  ]

  # ALB must use public subnets in different AZs
  subnets = [
    aws_subnet.public_1.id,
    aws_subnet.public_2.id
  ]

  # Learning environment: permit Terraform to destroy ALB
  enable_deletion_protection = false

  tags = {
    Name        = "three-tier-alb"
    Environment = "dev"
    Tier        = "presentation"
    ManagedBy   = "Terraform"
  }
}


# ============================================================
# ALB TARGET GROUP
# ============================================================
# Purpose:
#   - Group application EC2 instances.
#   - Forward HTTP traffic to instances on port 80.
#   - Perform periodic health checks.
# ============================================================

resource "aws_lb_target_group" "app" {

  # Target Group name
  name = "three-tier-app-tg"

  # Port on which EC2 application is listening
  port = 80

  # Application communicates using HTTP
  protocol = "HTTP"

  # Targets will be EC2 instances
  target_type = "instance"

  # Target Group belongs to our VPC
  vpc_id = aws_vpc.main.id

  # ----------------------------------------------------------
  # HEALTH CHECK CONFIGURATION
  # ----------------------------------------------------------
  # ALB checks the application regularly.
  # If an EC2 becomes unhealthy, traffic normally stops
  # being routed to that instance while healthy targets exist.
  # ----------------------------------------------------------

  health_check {

    # Application health endpoint
    path = "/"

    # Health check protocol
    protocol = "HTTP"

    # Perform health check every 30 seconds
    interval = 30

    # Wait maximum 5 seconds for response
    timeout = 5

    # 2 consecutive successes = healthy
    healthy_threshold = 2

    # 2 consecutive failures = unhealthy
    unhealthy_threshold = 2

    # Successful HTTP response code
    matcher = "200"
  }

  tags = {
    Name        = "three-tier-app-tg"
    Environment = "dev"
  }
}



# ============================================================
# TARGET GROUP ATTACHMENTS
# ============================================================
# Purpose:
#   - Register EC2 App 1 with Target Group.
#   - Register EC2 App 2 with Target Group.
# ============================================================


# Register EC2 App 1 (us-east-1a)
resource "aws_lb_target_group_attachment" "app_1" {

  # Target Group ARN
  target_group_arn = aws_lb_target_group.app.arn

  # EC2 App 1 Instance ID
  target_id = aws_instance.app_1.id

  # Application listening port
  port = 80
}


# Register EC2 App 2 (us-east-1b)
resource "aws_lb_target_group_attachment" "app_2" {

  # Same Target Group
  target_group_arn = aws_lb_target_group.app.arn

  # EC2 App 2 Instance ID
  target_id = aws_instance.app_2.id

  # Application listening port
  port = 80
}


# ============================================================
# APPLICATION LOAD BALANCER LISTENER
# ============================================================
# Purpose:
#   - Listen for incoming HTTP requests on port 80.
#   - Forward requests to the Application Target Group.
# ============================================================

resource "aws_lb_listener" "http" {

  # Attach listener to existing ALB
  load_balancer_arn = aws_lb.app.arn

  # Listen on HTTP port 80
  port = 80

  # HTTP protocol for learning
  protocol = "HTTP"

  # Default action when request is received
  default_action {

    # Forward request to Target Group
    type = "forward"

    # Target Group containing both EC2 instances
    target_group_arn = aws_lb_target_group.app.arn
  }
}