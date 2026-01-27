variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "eu-west-2"
}

variable "project_name" {
  description = "Name prefix for resources"
  type        = string
  default     = "vpc-analytics-dev"
}

variable "db_username" {
  description = "PostgreSQL master username"
  type        = string
  default     = "appadmin"
}

variable "project" {
  type        = string
  description = "Project or application name used for resource naming."
  default     = "analytics"
}

variable "env" {
  type        = string
  description = "Environment name used for resource naming."
  default     = "dev"
}

variable "enable_https" {
  description = "Whether to provision HTTPS for the ALB"
  type        = bool
  default     = false
}

variable "alb_domain_name" {
  description = "DNS name you will use for the ALB (e.g. analytics-dev.example.com)"
  type        = string
  default     = null
}

variable "route53_zone_id" {
  description = "Route 53 hosted zone ID for your domain"
  type        = string
  default     = null
}
