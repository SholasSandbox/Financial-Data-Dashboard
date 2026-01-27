variable "name" {
  description = "Name prefix for app resources (e.g., project-env)"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID for ALB target group"
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs for the ALB"
  type        = list(string)
}

variable "private_app_subnet_ids" {
  description = "Private app subnet IDs for the app instance"
  type        = list(string)
}

variable "alb_sg_id" {
  description = "Security group ID for the ALB"
  type        = string
}

variable "app_sg_id" {
  description = "Security group ID for the app"
  type        = string
}

variable "app_port" {
  description = "App listening port"
  type        = number
}

variable "app_instance_type" {
  description = "Instance type for the app node"
  type        = string
  default     = "t3.micro"
}

variable "app_instance_profile" {
  description = "IAM instance profile name/ARN for the app instance"
  type        = string
}

variable "app_ami_id" {
  description = "AMI ID for the app instance"
  type        = string
}

variable "enable_https" {
  description = "Enable HTTPS listener and HTTP->HTTPS redirect on the ALB"
  type        = bool
  default     = false
}

variable "alb_certificate_arn" {
  description = "ACM certificate ARN for the ALB HTTPS listener (required if enable_https=true)"
  type        = string
  default     = null
}

variable "enable_access_logs" {
  description = "Enable ALB access logs"
  type        = bool
  default     = false
}

variable "access_logs_bucket" {
  description = "S3 bucket name for ALB access logs (required if enable_access_logs=true)"
  type        = string
  default     = null
}

variable "access_logs_prefix" {
  description = "Prefix inside the S3 bucket for ALB access logs"
  type        = string
  default     = null
}

variable "aws_region" {
  description = "AWS region (used inside user_data)"
  type        = string
}

variable "db_secret_id" {
  description = "Secrets Manager secret ID/ARN for DB creds"
  type        = string
}

variable "db_host" {
  description = "DB host (used when secret does not include host)."
  type        = string
  default     = null
}

variable "db_port" {
  description = "DB port (used when secret does not include port)."
  type        = number
  default     = null
}

variable "db_name" {
  description = "DB name (used when secret does not include dbname)."
  type        = string
  default     = null
}

variable "tags" {
  description = "Common tags"
  type        = map(string)
  default     = {}
}

variable "tg_healthcheck_path" {
  description = "ALB Target Group health check path (e.g. /healthz or /readyz)"
  type        = string
  default     = "/healthz"

  validation {
    condition     = startswith(var.tg_healthcheck_path, "/")
    error_message = "tg_healthcheck_path must start with '/'."
  }
}
