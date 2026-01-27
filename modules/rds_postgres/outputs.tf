output "db_instance_id" {
  description = "RDS instance identifier"
  value       = aws_db_instance.this.id
}

output "db_endpoint" {
  description = "DB endpoint (hostname:port)"
  value       = aws_db_instance.this.endpoint
}

output "db_address" {
  description = "DB hostname"
  value       = aws_db_instance.this.address
}

output "db_port" {
  description = "DB port"
  value       = aws_db_instance.this.port
}

output "db_name" {
  description = "Database name"
  value       = var.db_name
}

output "db_secret_arn" {
  description = "Secrets Manager ARN for the RDS-managed master user secret."
  value       = var.manage_master_user_password && length(aws_db_instance.this.master_user_secret) > 0 ? aws_db_instance.this.master_user_secret[0].secret_arn : null
}
