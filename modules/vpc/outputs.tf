output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.this.id
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = [for s in aws_subnet.public : s.id]
}

output "private_app_subnet_ids" {
  description = "Private app subnet IDs"
  value       = [for s in aws_subnet.private_app : s.id]
}

output "igw_id" {
  description = "Internet Gateway ID"
  value       = aws_internet_gateway.this.id
}

output "nat_gateway_id" {
  description = "NAT Gateway ID"
  value       = var.enable_nat_gateway ? aws_nat_gateway.this[0].id : null
}

output "private_data_subnet_ids" {
  description = "Private data subnet IDs"
  value       = [for s in aws_subnet.private_data : s.id]
}

output "private_app_route_table_id" {
  description = "Route table ID for private app subnets"
  value       = aws_route_table.private_app.id
}

output "private_data_route_table_id" {
  description = "Route table ID for private data subnets"
  value       = aws_route_table.private_data[0].id
}
