variable "name" {
  description = "Name prefix for security groups"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID where security groups will be created"
  type        = string
}

variable "app_port" {
  description = "Port your app listens on behind the ALB (e.g., 80 or 8080)"
  type        = number
  default     = 80
}

variable "db_port" {
  description = "Database port (PostgreSQL is 5432)"
  type        = number
  default     = 5432
}

variable "tags" {
  description = "Common tags"
  type        = map(string)
  default     = {}
}

variable "enable_db_egress" {
  description = "If true, allow App SG egress to DB SG on db_port (e.g., 5432). Disable to simulate DB unreachable."
  type        = bool
  default     = true
}

variable "enable_db_ingress" {
  description = "If true, allow DB SG ingress from App SG on db_port (e.g., 5432). Disable to simulate DB blocked."
  type        = bool
  default     = true
}
