variable "aws_region" {
  description = "AWS region for state resources."
  type        = string
}

variable "state_bucket_name" {
  description = "S3 bucket name for Terraform state."
  type        = string
}

variable "lock_table_name" {
  description = "DynamoDB table name for Terraform state locks."
  type        = string
}

variable "tags" {
  description = "Common tags."
  type        = map(string)
  default     = {}
}
