output "db_secret_arn" {
  value = aws_secretsmanager_secret.db.arn
}

output "db_secret_name" {
  value = aws_secretsmanager_secret.db.name
}

output "alb_certificate_arn" {
  value = var.enable_https && length(aws_acm_certificate_validation.alb) > 0 ? aws_acm_certificate_validation.alb[0].certificate_arn : null
}

output "alb_alias_fqdn" {
  value = var.enable_https && length(aws_route53_record.alb_alias) > 0 ? aws_route53_record.alb_alias[0].fqdn : null
}

output "alb_logs_bucket_name" {
  value       = aws_s3_bucket.alb_logs.bucket
  description = "S3 bucket used for ALB access logs"
}

output "alb_logs_prefix" {
  value       = local.alb_logs_prefix_clean
  description = "Prefix inside the ALB log bucket"
}
