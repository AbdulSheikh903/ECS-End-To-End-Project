# ================================================================================
# SNS Topic
# ================================================================================
resource "aws_sns_topic" "it-tools-sns-topic" {
  name = "it-tools-sns-topic"

  tags = {
    Name        = "it-tools-sns-topic"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }

}

resource "aws_sns_topic_subscription" "it-tools-sns-topic-subscription" {
  topic_arn = aws_sns_topic.it-tools-sns-topic.arn
  protocol  = "email"
  endpoint  = var.email

}

# ================================================================================
# Alarms
# ================================================================================
resource "aws_cloudwatch_metric_alarm" "it-tools-alarm-unhealthy-host" {
  alarm_name          = "unhealthy_host"
  alarm_description   = "Alarm based on active unhealthy hosts"
  namespace           = "AWS/ApplicationELB"
  metric_name         = "UnHealthyHostCount"
  statistic           = "Maximum"
  comparison_operator = "GreaterThanThreshold"
  threshold           = 0
  period              = 60
  evaluation_periods  = 2
  alarm_actions       = [aws_sns_topic.it-tools-sns-topic.arn]

  dimensions = {
    LoadBalancer = aws_lb.it-tools-alb.arn_suffix
    TargetGroup  = aws_lb_target_group.it-tools-alb-target-group.arn_suffix
  }

  tags = {
    Name        = "it-tools-alarm-unhealthy-host"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }

}

resource "aws_cloudwatch_metric_alarm" "it-tools-alarm-5xx-count" {
  alarm_name          = "5xx_count"
  alarm_description   = "Watches how many 5xx server errors the load balancer returns"
  namespace           = "AWS/ApplicationELB"
  metric_name         = "HTTPCode_Target_5XX_Count"
  statistic           = "Sum"
  comparison_operator = "GreaterThanThreshold"
  threshold           = 5
  period              = 60
  evaluation_periods  = 2
  alarm_actions       = [aws_sns_topic.it-tools-sns-topic.arn]

  dimensions = {
    LoadBalancer = aws_lb.it-tools-alb.arn_suffix
    TargetGroup  = aws_lb_target_group.it-tools-alb-target-group.arn_suffix
  }

  tags = {
    Name        = "it-tools-alarm-5xx-count"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}