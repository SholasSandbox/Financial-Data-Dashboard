output "alb_dns_name" {
  value = module.app.alb_dns_name
}

output "module_app_target_group_arn" {
  value = module.app.target_group_arn
}

output "alb_logs_bucket_name" {
  value       = var.enable_alb_access_logs ? lookup(local.persistent_outputs, "alb_logs_bucket_name", null) : null
  description = "S3 bucket used for ALB access logs"
}

output "alarm_sns_topic_arn" {
  value       = var.enable_alarm_notifications ? aws_sns_topic.alarms[0].arn : null
  description = "SNS topic ARN for alarm notifications (null if disabled)"
}
