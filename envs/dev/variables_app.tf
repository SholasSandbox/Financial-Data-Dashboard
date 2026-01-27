variable "app_port" {
  type        = number
  description = "Port the app listens on behind the ALB."

  validation {
    condition     = var.app_port >= 1024 && var.app_port <= 65535
    error_message = "app_port must be between 1024 and 65535."
  }
}

variable "app_instance_type" {
  type        = string
  description = "EC2 instance type for the app node."
  default     = "t3.micro"
}

variable "tg_healthcheck_path" {
  type        = string
  description = "ALB target group health check path."
  default     = "/healthz"

  validation {
    condition     = startswith(var.tg_healthcheck_path, "/")
    error_message = "tg_healthcheck_path must start with '/'."
  }
}
