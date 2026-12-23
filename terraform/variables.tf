variable "aws_region" {
  description = "AWS region for the Tech Fest infrastructure"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Project name used for AWS resource tags"
  type        = string
  default     = "TechFest"
}

variable "vpc_cidr" {
  description = "CIDR range for the project VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR ranges for the two public subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "availability_zones" {
  description = "Availability zones for the public subnets"
  type        = list(string)
  default     = ["ap-south-1a", "ap-south-1b"]
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "server_count" {
  description = "Number of web servers to deploy"
  type        = number
  default     = 2

  validation {
    condition     = var.server_count >= 2
    error_message = "At least two web servers are required for load balancing."
  }
}

variable "allowed_ssh_cidr" {
  description = "Your public IP address in CIDR notation, for SSH access"
  type        = string

  validation {
    condition     = can(cidrhost(var.allowed_ssh_cidr, 0))
    error_message = "Enter a valid CIDR block, such as 203.0.113.10/32."
  }
}
