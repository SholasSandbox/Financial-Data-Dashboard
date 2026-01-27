variable "enable_alarm_notifications" {
  type        = bool
  description = "Enable SNS notifications for CloudWatch alarms."
  default     = false
}

variable "alarm_sns_topic_name" {
  type        = string
  description = "Optional SNS topic name for alarms. Defaults to <project>-<env>-alerts."
  default     = null
}

variable "alarm_sns_email_subscriptions" {
  type        = list(string)
  description = "Email addresses to subscribe to the alarm SNS topic."
  default     = []
}
