data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, var.az_count)

  tags = merge({
    Project     = var.name
    Environment = "dev"
    ManagedBy   = "terraform"
  }, var.tags)
}

module "vpc" {
  source = "../../modules/vpc"

  name                      = var.name
  vpc_cidr                  = var.vpc_cidr
  azs                       = local.azs
  public_subnet_cidrs       = var.public_subnet_cidrs
  private_app_subnet_cidrs  = var.private_app_subnet_cidrs
  private_data_subnet_cidrs = var.private_data_subnet_cidrs
  enable_nat_gateway        = var.enable_nat_gateway
  tags                      = local.tags
}


module "security_groups" {
  source = "../../modules/security_groups"

  name   = var.name
  vpc_id = module.vpc.vpc_id

  app_port = var.app_port
  db_port  = var.db_port

  tags = local.tags


  enable_db_egress  = var.enable_db_egress
  enable_db_ingress = var.enable_db_ingress
}
