variable "aws_region" {
  type = string
}

variable "name" {
  type = string
}

variable "az_count" {
  type    = number
  default = 2
}

variable "vpc_cidr" {
  type = string
}

variable "public_subnet_cidrs" {
  type = list(string)
}

variable "private_app_subnet_cidrs" {
  type = list(string)
}

variable "private_data_subnet_cidrs" {
  type = list(string)
}

variable "enable_nat_gateway" {
  type        = bool
  description = "Whether to provision a NAT Gateway for private app subnets."
  default     = true
}

variable "tags" {
  type    = map(string)
  default = {}
}

# any CIDRs / AZ count vars you currently use for module.vpc
# plus ports used by SG rules
variable "app_port" {
  type = number
}

variable "db_port" {
  type    = number
  default = 5432
}

variable "enable_db_egress" {
  description = "Controls App -> DB egress (db_port). Useful for DB-down testing."
  type        = bool
  default     = true
}

variable "enable_db_ingress" {
  description = "Controls DB <- App ingress (db_port). Useful for DB-down testing."
  type        = bool
  default     = true
}
