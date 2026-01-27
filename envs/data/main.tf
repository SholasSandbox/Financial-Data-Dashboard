module "rds_postgres" {
  source = "../../modules/rds_postgres"

  name       = var.project_name
  subnet_ids = data.terraform_remote_state.foundation.outputs.private_data_subnet_ids
  db_sg_id   = data.terraform_remote_state.foundation.outputs.db_sg_id

  db_name                     = "analytics"
  db_username                 = var.db_username
  db_password                 = var.db_password
  manage_master_user_password = var.manage_master_user_password

  # dev: keep it small; prod would be larger + Multi-AZ true
  instance_class    = "db.t4g.micro"
  allocated_storage = 20
  multi_az          = false

  tags = var.tags
}
