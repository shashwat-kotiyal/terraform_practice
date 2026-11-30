# ============================================================
# EC2 APPLICATION SERVER - TIER 2
# ============================================================
# Purpose:
#   - Create an EC2 instance inside Private App Subnet 1.
#   - Use Amazon Linux 2023.
#   - Attach the existing Application Security Group.
#   - Start a simple HTTP application on port 80.
#   - Do not assign a public IP address.
#
# Traffic Flow:
#   Internet -> ALB -> Private EC2 -> RDS (later)
# ============================================================


# ------------------------------------------------------------
# STEP 1: GET AMAZON LINUX 2023 AMI
# ------------------------------------------------------------
# AWS Systems Manager maintains a public parameter containing
# the current Amazon Linux 2023 AMI ID for this region.
#
# We use this parameter instead of hardcoding an AMI ID.
# ------------------------------------------------------------

data "aws_ssm_parameter" "amazon_linux" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}


# ------------------------------------------------------------
# STEP 2: CREATE EC2 INSTANCE
# ------------------------------------------------------------
# Amazon Linux 2023 AMI ID
# Instance size for learning
# Deploy EC2 in existing private application subnet
# Attach Application Security Group
# Disable public IPv4 assignment
# Root EBS volume configuration
resource "aws_instance" "app_1" {
  ami = data.aws_ssm_parameter.amazon_linux.value
  instance_type = "t3.micro"
  subnet_id = aws_subnet.private_app_1.id
  vpc_security_group_ids = [
    aws_security_group.app.id
  ]
  associate_public_ip_address = false
  root_block_device {
    volume_size = 8
    volume_type = "gp3"
    encrypted   = true
  }

  # ----------------------------------------------------------
  # USER DATA
  # ----------------------------------------------------------
  # User data executes during the first boot.
  #
  # Start a basic Python HTTP server on port 80.
  # Create an index.html file to identify our application.
  #
  # This is a learning demo, not a production HTTP server.
  # ----------------------------------------------------------

  user_data = <<-EOF
    #!/bin/bash
    set -eux

    mkdir -p /opt/three-tier-app

    cat > /opt/three-tier-app/index.html <<'HTML'
    <html>
      <body>
        <h1>Hello from AWS 3-Tier Architecture</h1>
        <p>Application running on Private EC2 Instance 1</p>
      </body>
    </html>
    HTML

    cat > /etc/systemd/system/three-tier-app.service <<'SERVICE'
    [Unit]
    Description=Three Tier Demo HTTP Server
    After=network.target

    [Service]
    Type=simple
    WorkingDirectory=/opt/three-tier-app
    ExecStart=/usr/bin/python3 -m http.server 80 --bind 0.0.0.0
    Restart=always
    RestartSec=5

    [Install]
    WantedBy=multi-user.target
    SERVICE

    systemctl daemon-reload
    systemctl enable --now three-tier-app.service
  EOF

  # Resource tags
  tags = {
    Name        = "three-tier-app-ec2-1"
    Environment = "dev"
    Tier        = "application"
    ManagedBy   = "Terraform"
  }
}


# ============================================================
# SECOND EC2 APPLICATION SERVER - AVAILABILITY ZONE 2
# ============================================================
# Purpose:
#   - Deploy a second application server in us-east-1b.
#   - Improve availability across two Availability Zones.
#   - Attach the same Application Security Group.
#   - Run a simple HTTP application on port 80.
#
# Traffic Flow (after ALB creation):
#   Internet -> ALB -> EC2 App 1 / EC2 App 2
# ============================================================

resource "aws_instance" "app_2" {

  # Use the same Amazon Linux 2023 AMI as App 1
  ami = data.aws_ssm_parameter.amazon_linux.value

  # EC2 instance size
  instance_type = "t3.micro"

  # Deploy in second private application subnet
  # This subnet belongs to us-east-1b
  subnet_id = aws_subnet.private_app_2.id

  # Attach the existing Application Security Group
  vpc_security_group_ids = [
    aws_security_group.app.id
  ]

  # Do not assign public IP
  associate_public_ip_address = false

  # Root EBS storage
  root_block_device {
    volume_size = 8
    volume_type = "gp3"
    encrypted   = true
  }

  # ----------------------------------------------------------
  # USER DATA - APPLICATION STARTUP
  # ----------------------------------------------------------
  # Create a basic HTML page and run Python HTTP server.
  # App 2 returns a different message from App 1 so that
  # we can verify ALB traffic distribution later.
  # ----------------------------------------------------------

  user_data = <<-EOF
    #!/bin/bash
    set -eux

    mkdir -p /opt/three-tier-app

    cat > /opt/three-tier-app/index.html <<'HTML'
    <html>
      <body>
        <h1>Hello from AWS 3-Tier Architecture</h1>
        <p>Application running on Private EC2 Instance 2</p>
      </body>
    </html>
    HTML

    cat > /etc/systemd/system/three-tier-app.service <<'SERVICE'
    [Unit]
    Description=Three Tier Demo HTTP Server
    After=network.target

    [Service]
    Type=simple
    WorkingDirectory=/opt/three-tier-app
    ExecStart=/usr/bin/python3 -m http.server 80 --bind 0.0.0.0
    Restart=always
    RestartSec=5

    [Install]
    WantedBy=multi-user.target
    SERVICE

    systemctl daemon-reload
    systemctl enable --now three-tier-app.service
  EOF

  # Resource identification
  tags = {
    Name        = "three-tier-app-ec2-2"
    Environment = "dev"
    Tier        = "application"
    ManagedBy   = "Terraform"
  }
}