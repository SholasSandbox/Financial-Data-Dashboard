locals {
  alarm_topic_name = coalesce(var.alarm_sns_topic_name, "${local.name}-alerts")

  alarm_action_arns = var.enable_alarm_notifications ? [aws_sns_topic.alarms[0].arn] : []
}

resource "aws_sns_topic" "alarms" {
  count = var.enable_alarm_notifications ? 1 : 0
  name  = local.alarm_topic_name

  tags = merge(local.tags, { Name = local.alarm_topic_name })
}

resource "aws_sns_topic_policy" "alarms" {
  count = var.enable_alarm_notifications ? 1 : 0

  arn = aws_sns_topic.alarms[0].arn
  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Sid       = "AllowCWPublish"
        Effect    = "Allow"
        Principal = { Service = "cloudwatch.amazonaws.com" }
        Action    = "sns:Publish"
        Resource  = aws_sns_topic.alarms[0].arn
      }
    ]
  })
}

resource "aws_sns_topic_subscription" "alarms_email" {
  count = var.enable_alarm_notifications ? length(var.alarm_sns_email_subscriptions) : 0

  topic_arn = aws_sns_topic.alarms[0].arn
  protocol  = "email"
  endpoint  = var.alarm_sns_email_subscriptions[count.index]
}
