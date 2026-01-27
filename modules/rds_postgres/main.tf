#############################################
# DB Subnet Group (must be private-data subnets)
#############################################

resource "aws_db_subnet_group" "this" {
  name       = "${var.name}-db-subnet-group"
  subnet_ids = var.subnet_ids

  tags = merge(var.tags, {
    Name = "${var.name}-db-subnet-group"
    Tier = "private-data"
  })
}

#############################################
# PostgreSQL RDS instance (dev-friendly defaults)
#############################################

resource "aws_db_instance" "this" {
  identifier = "${var.name}-postgres"

  engine         = "postgres"
  engine_version = "16" # stable modern version; can adjust later

  instance_class    = var.instance_class
  allocated_storage = var.allocated_storage
  storage_type      = "gp3"

  db_name                     = var.db_name
  username                    = var.db_username
  password                    = var.manage_master_user_password ? null : var.db_password
  manage_master_user_password = var.manage_master_user_password

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [var.db_sg_id]

  publicly_accessible = false
  multi_az            = var.multi_az

  # Dev hygiene: easier teardown
  skip_final_snapshot = true
  deletion_protection = false

  # Keep it simple for dev; for prod you’d raise this
  backup_retention_period = 1

  tags = merge(var.tags, {
    Name = "${var.name}-postgres"
    Tier = "private-data"
  })

  lifecycle {
    precondition {
      condition     = var.manage_master_user_password || (var.db_password != null && var.db_password != "")
      error_message = "db_password must be set when manage_master_user_password is false."
    }
  }
}
