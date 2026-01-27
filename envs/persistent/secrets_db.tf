locals {
  secret_name = "${var.name}/${var.db_secret_suffix}"
  merged_tags = merge(var.tags, { Name = "${var.name}-db-secret" })
}

resource "aws_secretsmanager_secret" "db" {
  name                    = local.secret_name
  recovery_window_in_days = var.recovery_window_in_days
  tags                    = local.merged_tags
}

# If you ever choose to have TF manage the value (stores it in state!), uncomment and supply a json string:
# resource "aws_secretsmanager_secret_version" "db" {
#   secret_id     = aws_secretsmanager_secret.db.id
#   secret_string = var.db_secret_string  # e.g., jsonencode({username=..., password=..., dbname=..., host=..., port=5432})
# }
