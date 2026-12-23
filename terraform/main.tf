# Find the latest official Ubuntu 24.04 LTS AMI
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Create the VPC
resource "aws_vpc" "techfest" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "TechFest-VPC"
  }
}

# Create the Internet Gateway
resource "aws_internet_gateway" "techfest" {
  vpc_id = aws_vpc.techfest.id

  tags = {
    Name = "TechFest-Internet-Gateway"
  }
}

# Create two public subnets
resource "aws_subnet" "public" {
  count = length(var.public_subnet_cidrs)

  vpc_id                  = aws_vpc.techfest.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name = "TechFest-Public-Subnet-${count.index + 1}"
  }
}

# Create a route table for internet access
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.techfest.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.techfest.id
  }

  tags = {
    Name = "TechFest-Public-Route-Table"
  }
}

# Associate each public subnet with the route table
resource "aws_route_table_association" "public" {
  count = length(aws_subnet.public)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# Security group for the Application Load Balancer
resource "aws_security_group" "alb" {
  name        = "TechFest-ALB-SG"
  description = "Allow HTTP website traffic"
  vpc_id      = aws_vpc.techfest.id

  ingress {
    description = "Allow HTTP from internet"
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
    Name = "TechFest-ALB-SG"
  }
}

# Security group for the EC2 web servers
resource "aws_security_group" "web" {
  name        = "TechFest-Web-SG"
  description = "Allow SSH from administrator and HTTP from ALB"
  vpc_id      = aws_vpc.techfest.id

  ingress {
    description = "SSH from administrator IP only"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  ingress {
    description     = "HTTP only from the load balancer"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    description = "Allow outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "TechFest-Web-SG"
  }
}

# Register the public SSH key with AWS
resource "aws_key_pair" "techfest" {
  key_name   = "TechFest-Lab15-Key"
  public_key = file(pathexpand("~/.ssh/techfest_lab15.pub"))
}

# Create the EC2 instances
resource "aws_instance" "web" {
  count = var.server_count

  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public[count.index % length(aws_subnet.public)].id
  vpc_security_group_ids      = [aws_security_group.web.id]
  key_name                    = aws_key_pair.techfest.key_name
  associate_public_ip_address = true

  root_block_device {
    volume_size = 8
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name = "TechFest-Web-Server-${count.index + 1}"
  }
}

# Create a target group for the web servers
resource "aws_lb_target_group" "web" {
  name     = "techfest-web-targets"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.techfest.id

  health_check {
    enabled             = true
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = {
    Name = "TechFest-Web-Target-Group"
  }
}

# Create the Application Load Balancer
resource "aws_lb" "techfest" {
  name               = "techfest-load-balancer"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = aws_subnet.public[*].id

  tags = {
    Name = "TechFest-Application-Load-Balancer"
  }
}

# Create an HTTP listener
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.techfest.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web.arn
  }
}

# Register each EC2 server with the target group
resource "aws_lb_target_group_attachment" "web" {
  count = var.server_count

  target_group_arn = aws_lb_target_group.web.arn
  target_id        = aws_instance.web[count.index].id
  port             = 80
}
