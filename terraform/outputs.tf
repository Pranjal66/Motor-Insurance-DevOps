
output "vpc_id" {
  description = "Motor Insurance VPC ID"
  value       = aws_vpc.motor_vpc.id
}

output "vpc_cidr" {
  description = "VPC CIDR block"
  value       = aws_vpc.motor_vpc.cidr_block
}

output "subnet_ids" {
  description = "All six subnet IDs"
  value = {
    for name, subnet in aws_subnet.subnet :
    name => subnet.id
  }
}

output "internet_gateway_id" {
  description = "Internet Gateway ID"
  value       = aws_internet_gateway.igw.id
}

output "security_group_ids" {
  description = "Motor Insurance security group IDs"

  value = {
    alb = aws_security_group.alb_sg.id
    web = aws_security_group.web_sg.id
    app = aws_security_group.app_sg.id
    db  = aws_security_group.db_sg.id
  }
}
