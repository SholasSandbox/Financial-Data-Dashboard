data "aws_secretsmanager_secret" "db_creds" {
  arn = data.terraform_remote_state.data.outputs.db_secret_arn
}

output "db_secret_id" {
  value = data.aws_secretsmanager_secret.db_creds.id
}

output "db_secret_arn" {
  value = data.aws_secretsmanager_secret.db_creds.arn
}
