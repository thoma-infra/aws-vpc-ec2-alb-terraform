output "alb_dns_name" {
  description = "Open http://<this value> to verify the stack"
  value       = aws_lb.main.dns_name
}

output "vpc_id" {
  description = "ID of the created VPC"
  value       = aws_vpc.main.id
}

output "instance_id" {
  description = "ID of the web server instance (use SSM Session Manager to connect)"
  value       = aws_instance.web.id
}

output "nat_gateway_enabled" {
  description = "Whether the NAT Gateway layout is active"
  value       = var.enable_nat_gateway
}
