variable "enable_alb_access_logs" {
  type        = bool
  description = "Enable ALB access logging to S3."
  default     = false
}

variable "enable_latency_alarm" {
  type        = bool
  description = "Create a p95 latency alarm for the ALB."
  default     = true
}

variable "alb_latency_p95_threshold" {
  type        = number
  description = "Threshold in seconds for ALB p95 latency alarm."
  default     = 2
}
