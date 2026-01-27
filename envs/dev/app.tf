locals {
  persistent_outputs = try(data.terraform_remote_state.persistent[0].outputs, {})
}

module "app" {
  source = "../../modules/app"

  name                   = local.name
  vpc_id                 = data.terraform_remote_state.foundation.outputs.vpc_id
  public_subnet_ids      = data.terraform_remote_state.foundation.outputs.public_subnet_ids
  private_app_subnet_ids = data.terraform_remote_state.foundation.outputs.private_app_subnet_ids

  alb_sg_id = data.terraform_remote_state.foundation.outputs.alb_sg_id
  app_sg_id = data.terraform_remote_state.foundation.outputs.app_sg_id

  app_port             = var.app_port
  tg_healthcheck_path  = var.tg_healthcheck_path
  app_instance_type    = var.app_instance_type
  app_instance_profile = aws_iam_instance_profile.ssm_ec2_profile.name
  app_ami_id           = data.aws_ami.al2023.id

  aws_region   = var.aws_region
  db_secret_id = data.terraform_remote_state.data.outputs.db_secret_arn
  db_host      = data.terraform_remote_state.data.outputs.db_host
  db_port      = data.terraform_remote_state.data.outputs.db_port
  db_name      = data.terraform_remote_state.data.outputs.db_name

  enable_https       = var.enable_https
  enable_access_logs = var.enable_alb_access_logs
  access_logs_bucket = var.enable_alb_access_logs ? lookup(local.persistent_outputs, "alb_logs_bucket_name", null) : null
  access_logs_prefix = var.enable_alb_access_logs ? lookup(local.persistent_outputs, "alb_logs_prefix", null) : null

  alb_certificate_arn = var.enable_https ? lookup(local.persistent_outputs, "alb_certificate_arn", null) : null

  tags = local.tags

  # Bucket lives in persistent stack; apply that first when enabling ALB logs.
}
