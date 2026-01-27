variable "aws_region" { type = string }

# Required env-qualified name (e.g., analytics-dev) to scope resources per env
variable "name" { type = string }

variable "tags" {
  type    = map(string)
  default = {}
}

# Suffix to append to the secret; combined with name to avoid collisions
variable "db_secret_suffix" {
  type        = string
  default     = "db"
  description = "Suffix appended to name for the DB secret (final name: <name>/<suffix>)."
}

# Secret deletion recovery window (days). AWS requires 7-30. Use 7 for quicker dev cleanup, 30 for safer.
variable "recovery_window_in_days" {
  type        = number
  default     = 30
  description = "Recovery window for secret deletion (7-30 days)."
}

# HTTPS / DNS inputs
variable "enable_https" {
  description = "Whether to provision ACM certificate and DNS validation"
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

# Existing ALB name to point the alias at (e.g., analytics-dev-alb)
variable "alb_name" {
  description = "Name of the ALB to alias (must already exist)"
  type        = string
  default     = null
}

variable "enable_alb_alias" {
  description = "Whether to create the Route53 alias pointing at the ALB."
  type        = bool
  default     = true
}

variable "alb_logs_bucket_name" {
  type        = string
  description = "Optional override for the ALB access log bucket name."
  default     = null
}

variable "alb_logs_prefix" {
  type        = string
  description = "Prefix inside the ALB log bucket (no leading/trailing slash)."
  default     = "alb"
}
