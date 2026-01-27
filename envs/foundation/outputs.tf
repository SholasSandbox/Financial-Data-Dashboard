output "vpc_id" { value = module.vpc.vpc_id }
output "public_subnet_ids" { value = module.vpc.public_subnet_ids }
output "private_app_subnet_ids" { value = module.vpc.private_app_subnet_ids }
output "private_data_subnet_ids" { value = module.vpc.private_data_subnet_ids }
output "private_app_route_table_id" { value = module.vpc.private_app_route_table_id }
output "private_data_route_table_id" { value = module.vpc.private_data_route_table_id }

output "alb_sg_id" { value = module.security_groups.alb_sg_id }
output "app_sg_id" { value = module.security_groups.app_sg_id }
output "db_sg_id" { value = module.security_groups.db_sg_id }
