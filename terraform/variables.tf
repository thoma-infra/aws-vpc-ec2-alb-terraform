variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "ap-northeast-1"
}

variable "project_name" {
  description = "Name prefix for resources and tags"
  type        = string
  default     = "portfolio-web"
}

variable "instance_type" {
  description = "EC2 instance type for the web server"
  type        = string
  default     = "t3.micro"
}

variable "enable_nat_gateway" {
  description = <<-EOT
    true  = EC2 in a private subnet behind a NAT Gateway (production-style,
            but the NAT Gateway costs ~$0.062/hour in Tokyo while it exists)
    false = EC2 in a public subnet, reachable only through the ALB security
            group (default; cheapest for short verification runs)
  EOT
  type        = bool
  default     = false
}
