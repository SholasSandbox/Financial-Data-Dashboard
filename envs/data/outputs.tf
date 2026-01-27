output "db_endpoint" {
  value       = module.rds_postgres.db_endpoint
  description = "PostgreSQL endpoint (hostname:port)"
}

output "db_host" {
  value       = module.rds_postgres.db_address
  description = "PostgreSQL hostname"
}

output "db_port" {
  value       = module.rds_postgres.db_port
  description = "PostgreSQL port"
}

output "db_name" {
  value       = module.rds_postgres.db_name
  description = "PostgreSQL database name"
}

output "db_secret_arn" {
  value       = module.rds_postgres.db_secret_arn
  description = "Secrets Manager ARN for the RDS-managed master user secret"
}
