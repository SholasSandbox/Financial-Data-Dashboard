resource "aws_cloudwatch_metric_alarm" "tg_unhealthy_hosts" {
  alarm_name          = "${local.name}-tg-unhealthy-hosts"
  alarm_description   = "Target group has unhealthy hosts."
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  metric_name         = "UnHealthyHostCount"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  statistic           = "Maximum"
  threshold           = 0

  dimensions = {
    TargetGroup  = module.app.target_group_arn_suffix
    LoadBalancer = module.app.alb_arn_suffix
  }

  alarm_actions             = local.alarm_action_arns
  ok_actions                = local.alarm_action_arns
  insufficient_data_actions = []

  treat_missing_data = "notBreaching"
}

resource "aws_cloudwatch_metric_alarm" "alb_5xx" {
  alarm_name          = "${local.name}-alb-5xx"
  alarm_description   = "ALB is returning 5XX responses."
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  metric_name         = "HTTPCode_ELB_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = 300
  statistic           = "Sum"
  threshold           = 0

  dimensions = {
    LoadBalancer = module.app.alb_arn_suffix
    TargetGroup  = module.app.target_group_arn_suffix
  }

  alarm_actions             = local.alarm_action_arns
  ok_actions                = local.alarm_action_arns
  insufficient_data_actions = []

  treat_missing_data = "notBreaching"
}

resource "aws_cloudwatch_metric_alarm" "tg_5xx" {
  alarm_name          = "${local.name}-tg-5xx"
  alarm_description   = "Target group is returning 5XX responses."
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  metric_name         = "HTTPCode_Target_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = 300
  statistic           = "Sum"
  threshold           = 0

  dimensions = {
    LoadBalancer = module.app.alb_arn_suffix
    TargetGroup  = module.app.target_group_arn_suffix
  }

  alarm_actions             = local.alarm_action_arns
  ok_actions                = local.alarm_action_arns
  insufficient_data_actions = []

  treat_missing_data = "notBreaching"
}

resource "aws_cloudwatch_metric_alarm" "alb_latency_p95" {
  count               = var.enable_latency_alarm ? 1 : 0
  alarm_name          = "${local.name}-alb-latency-p95"
  alarm_description   = "ALB p95 latency above threshold."
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  metric_name         = "TargetResponseTime"
  namespace           = "AWS/ApplicationELB"
  period              = 300
  extended_statistic  = "p95"
  threshold           = var.alb_latency_p95_threshold

  dimensions = {
    LoadBalancer = module.app.alb_arn_suffix
  }

  alarm_actions             = local.alarm_action_arns
  ok_actions                = local.alarm_action_arns
  insufficient_data_actions = []

  treat_missing_data = "notBreaching"
}
