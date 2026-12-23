output "vpc_id" {
  description = "ID of the TechFest VPC"
  value       = aws_vpc.techfest.id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = aws_subnet.public[*].id
}

output "instance_ids" {
  description = "IDs of the EC2 web servers"
  value       = aws_instance.web[*].id
}

output "instance_public_ips" {
  description = "Public IP addresses of the EC2 web servers"
  value       = aws_instance.web[*].public_ip
}

output "load_balancer_dns" {
  description = "DNS name of the Application Load Balancer"
  value       = aws_lb.techfest.dns_name
}

output "website_url" {
  description = "Public URL of the TechFest website"
  value       = "http://${aws_lb.techfest.dns_name}"
}
