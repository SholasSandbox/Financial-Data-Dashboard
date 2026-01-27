resource "aws_acm_certificate" "alb" {
  count             = var.enable_https ? 1 : 0
  domain_name       = var.alb_domain_name
  validation_method = "DNS"
  lifecycle { create_before_destroy = true }
  tags = var.tags
}

locals {
  alb_validation_records = var.enable_https ? {
    for dvo in aws_acm_certificate.alb[0].domain_validation_options :
    dvo.domain_name => {
      name   = dvo.resource_record_name
      type   = dvo.resource_record_type
      record = dvo.resource_record_value
    }
  } : {}
}

# DNS validation records in Route 53
resource "aws_route53_record" "alb_validation" {
  for_each = local.alb_validation_records

  zone_id = var.route53_zone_id
  name    = each.value.name
  type    = each.value.type
  ttl     = 60
  records = [each.value.record]
}

resource "aws_acm_certificate_validation" "alb" {
  count                   = var.enable_https ? 1 : 0
  certificate_arn         = aws_acm_certificate.alb[0].arn
  validation_record_fqdns = [for r in aws_route53_record.alb_validation : r.fqdn]
}

# Alias record pointing your domain to the existing ALB
data "aws_lb" "target" {
  count = var.enable_https && var.enable_alb_alias && var.alb_name != null ? 1 : 0
  name  = var.alb_name
}

resource "aws_route53_record" "alb_alias" {
  count   = var.enable_https && var.enable_alb_alias && var.alb_domain_name != null && var.route53_zone_id != null && var.alb_name != null ? 1 : 0
  zone_id = var.route53_zone_id
  name    = var.alb_domain_name
  type    = "A"

  alias {
    name                   = data.aws_lb.target[0].dns_name
    zone_id                = data.aws_lb.target[0].zone_id
    evaluate_target_health = true
  }
}
