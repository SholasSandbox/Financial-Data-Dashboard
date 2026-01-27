variable "aws_region" {
  type = string
}

variable "name" {
  type = string
}

variable "project_name" {
  description = "Name prefix for resources"
  type        = string
}

variable "db_username" {
  description = "PostgreSQL master username"
  type        = string
  default     = "appadmin"
}

variable "db_password" {
  description = "PostgreSQL master password (do NOT commit)"
  type        = string
  sensitive   = true
  default     = null
}

variable "manage_master_user_password" {
  description = "Let RDS manage the master password in Secrets Manager."
  type        = bool
  default     = true
}

variable "tags" {
  type = map(string)
}
