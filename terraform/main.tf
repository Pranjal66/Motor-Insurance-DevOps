
# Motor Insurance VPC

resource "aws_vpc" "motor_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name        = "${var.project_name}-VPC"
    Environment = "Dev"
    Project     = var.project_name
  }
}

# Internet Gateway

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.motor_vpc.id

  tags = {
    Name = "${var.project_name}-IGW"
  }
}

# Subnet definitions

locals {
  subnets = {
    public_a = {
      cidr   = "10.20.1.0/24"
      az     = "us-east-1a"
      public = true
      route  = "public"
    }

    public_b = {
      cidr   = "10.20.2.0/24"
      az     = "us-east-1b"
      public = true
      route  = "public"
    }

    app_a = {
      cidr   = "10.20.11.0/24"
      az     = "us-east-1a"
      public = false
      route  = "app"
    }

    app_b = {
      cidr   = "10.20.12.0/24"
      az     = "us-east-1b"
      public = false
      route  = "app"
    }

    db_a = {
      cidr   = "10.20.21.0/24"
      az     = "us-east-1a"
      public = false
      route  = "database"
    }

    db_b = {
      cidr   = "10.20.22.0/24"
      az     = "us-east-1b"
      public = false
      route  = "database"
    }
  }
}

# Create six subnets

resource "aws_subnet" "subnet" {
  for_each = local.subnets

  vpc_id                  = aws_vpc.motor_vpc.id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = each.value.public

  tags = {
    Name = "${var.project_name}-${each.key}"
    Tier = each.value.route
  }
}

# Public route table

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.motor_vpc.id

  tags = {
    Name = "${var.project_name}-Public-RT"
  }
}

# Public route to Internet Gateway

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.igw.id
}

# Private application route table

resource "aws_route_table" "app" {
  vpc_id = aws_vpc.motor_vpc.id

  tags = {
    Name = "${var.project_name}-Private-App-RT"
  }
}

# Private database route table

resource "aws_route_table" "database" {
  vpc_id = aws_vpc.motor_vpc.id

  tags = {
    Name = "${var.project_name}-Private-DB-RT"
  }
}

# Route table associations

locals {
  route_table_ids = {
    public   = aws_route_table.public.id
    app      = aws_route_table.app.id
    database = aws_route_table.database.id
  }
}

resource "aws_route_table_association" "subnet_association" {
  for_each = local.subnets

  subnet_id      = aws_subnet.subnet[each.key].id
  route_table_id = local.route_table_ids[each.value.route]
}



# 1. Application Load Balancer Security Group

resource "aws_security_group" "alb_sg" {
  name        = "${var.project_name}-ALB-SG"
  description = "Public access to load balancer"
  vpc_id      = aws_vpc.motor_vpc.id

  ingress {
    description = "HTTP access"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS access"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-ALB-SG"
  }
}

# 2. Web Server Security Group

resource "aws_security_group" "web_sg" {
  name        = "${var.project_name}-WEB-SG"
  description = "Allow traffic only from ALB"
  vpc_id      = aws_vpc.motor_vpc.id

  ingress {
    description     = "Nginx from ALB"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-WEB-SG"
  }
}

# 3. Application Server Security Group

resource "aws_security_group" "app_sg" {
  name        = "${var.project_name}-APP-SG"
  description = "Allow application traffic from web tier"
  vpc_id      = aws_vpc.motor_vpc.id

  ingress {
    description     = "Application port from web tier"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.web_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-APP-SG"
  }
}

# 4. Oracle Database Security Group

resource "aws_security_group" "db_sg" {
  name        = "${var.project_name}-DB-SG"
  description = "Allow Oracle access from application tier"
  vpc_id      = aws_vpc.motor_vpc.id

  ingress {
    description     = "Oracle database port"
    from_port       = 1521
    to_port         = 1521
    protocol        = "tcp"
    security_groups = [aws_security_group.app_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-DB-SG"
  }
}


# Amazon Linux 2023 AMI
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Web Server EC2
resource "aws_instance" "web_server" {
  ami           = data.aws_ami.amazon_linux.id
  instance_type = "t3.micro"

  subnet_id = aws_subnet.subnet["public_a"].id

  vpc_security_group_ids = [
    aws_security_group.web_sg.id
  ]

  key_name = var.key_name

  user_data = <<-EOF
    #!/bin/bash
    dnf install -y nginx
    systemctl enable nginx
    systemctl start nginx

    echo "<h1>Motor Insurance Web Server</h1>" \
      > /usr/share/nginx/html/index.html
  EOF

  tags = {
    Name = "${var.project_name}-WEB"
  }
}

# Application Load Balancer

resource "aws_lb" "motor_alb" {
  name               = "${var.project_name}-ALB"
  internal           = false
  load_balancer_type = "application"

  security_groups = [
    aws_security_group.alb_sg.id
  ]

  subnets = [
    aws_subnet.subnet["public_a"].id,
    aws_subnet.subnet["public_b"].id
  ]

  tags = {
    Name = "${var.project_name}-ALB"
  }
}

resource "aws_lb_target_group" "web_tg" {
  name     = "${var.project_name}-WEB-TG"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.motor_vpc.id

  health_check {
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = {
    Name = "${var.project_name}-WEB-TG"
  }
}

resource "aws_lb_target_group_attachment" "web_attachment" {
  target_group_arn = aws_lb_target_group.web_tg.arn
  target_id        = aws_instance.web_server.id
  port             = 80
}

resource "aws_lb_listener" "web_listener" {
  load_balancer_arn = aws_lb.motor_alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web_tg.arn
  }
}

output "alb_dns_name" {
  value = aws_lb.motor_alb.dns_name
}


# Application Server EC2

resource "aws_instance" "app_server" {
  ami           = data.aws_ami.amazon_linux.id
  instance_type = "t3.micro"

  subnet_id = aws_subnet.subnet["app_a"].id

  vpc_security_group_ids = [
    aws_security_group.app_sg.id
  ]

  user_data = <<-EOF
    #!/bin/bash
    set -eux

    mkdir -p /opt/motor-app

    cat > /opt/motor-app/index.html <<'HTML'
    <h1>Motor Insurance Application Server</h1>
    <p>Application Tier is running successfully.</p>
    HTML

    cat > /etc/systemd/system/motor-app.service <<'SERVICE'
    [Unit]
    Description=Motor Insurance Application
    After=network.target

    [Service]
    Type=simple
    ExecStart=/usr/bin/python3 -m http.server 8080 --directory /opt/motor-app
    Restart=always

    [Install]
    WantedBy=multi-user.target
    SERVICE

    systemctl daemon-reload
    systemctl enable --now motor-app
  EOF

  tags = {
    Name = "${var.project_name}-APP"
  }
}

output "app_private_ip" {
  value = aws_instance.app_server.private_ip
}


# =====================================
# EC2 Launch Template for Web Tier
# =====================================

resource "aws_launch_template" "web_lt" {
  name_prefix   = "${var.project_name}-WEB-LT-"
  image_id      = data.aws_ami.amazon_linux.id
  instance_type = "t3.micro"
  key_name      = var.key_name

  vpc_security_group_ids = [
    aws_security_group.web_sg.id
  ]

  user_data = base64encode(<<-EOF
    #!/bin/bash
    dnf install -y nginx
    systemctl enable nginx
    systemctl start nginx

    cat > /usr/share/nginx/html/index.html <<'HTML'
    <h1>Motor Insurance Web Server</h1>
    <p>Web Tier running through Auto Scaling.</p>
    HTML
  EOF
  )

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name = "${var.project_name}-WEB-ASG"
    }
  }
}

# =====================================
# Auto Scaling Group
# =====================================

resource "aws_autoscaling_group" "web_asg" {
  name = "${var.project_name}-WEB-ASG"

  min_size         = 1
  desired_capacity = 2
  max_size         = 4

  vpc_zone_identifier = [
    aws_subnet.subnet["public_a"].id,
    aws_subnet.subnet["public_b"].id
  ]

  target_group_arns = [
    aws_lb_target_group.web_tg.arn
  ]

  health_check_type         = "ELB"
  health_check_grace_period = 180

  launch_template {
    id      = aws_launch_template.web_lt.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${var.project_name}-WEB-ASG"
    propagate_at_launch = true
  }
}

