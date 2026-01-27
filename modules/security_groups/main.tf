#############################################
# ALB Security Group
# - Inbound: HTTPS from internet (optionally HTTP for redirect)
# - Outbound: allow all (placeholder until targets exist)
#############################################

resource "aws_security_group" "alb" {
  name_prefix = "${var.name}-alb-"
  description = "ALB security group"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = "${var.name}-alb-sg"
    Tier = "public"
  })

  lifecycle {
    ignore_changes = [ingress, egress]
  }
}

#############################################
# App Security Group
# - Outbound: HTTPS for SSM/AWS APIs + Postgres to DB SG (via SG rule below)
# - Inbound from ALB: define later when you actually deploy ALB/app (avoid cycles now)
#############################################

resource "aws_security_group" "app" {
  name_prefix = "${var.name}-app-"
  description = "App tier security group"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = "${var.name}-app-sg"
    Tier = "private-app"
  })

  lifecycle {
    ignore_changes = [ingress, egress]
  }
}

#############################################
# DB Security Group
# - Inbound Postgres is defined via aws_security_group_rule to avoid cycles
#############################################

resource "aws_security_group" "db" {
  name_prefix = "${var.name}-db-"
  description = "DB tier security group"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = "${var.name}-db-sg"
    Tier = "private-data"
  })

  lifecycle {
    ignore_changes = [ingress, egress]
  }
}

#############################################
# SG Rules (separate resources to avoid cycles)
#############################################

# App -> DB (ingress on DB)
resource "aws_security_group_rule" "app_to_db_postgres_ingress" {

  count = var.enable_db_ingress ? 1 : 0

  type                     = "ingress"
  security_group_id        = aws_security_group.db.id
  from_port                = var.db_port
  to_port                  = var.db_port
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.app.id
  description              = "Postgres from App tier"
}

resource "aws_security_group_rule" "app_to_db_postgres_egress" {
  count = var.enable_db_egress ? 1 : 0

  type                     = "egress"
  security_group_id        = aws_security_group.app.id
  from_port                = var.db_port
  to_port                  = var.db_port
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.db.id
  description              = "Postgres to DB tier"
}

#############################################
#############################################
# ALB -> App rules
#############################################

# ALB ingress from internet (HTTP/HTTPS)
resource "aws_security_group_rule" "alb_http_in" {
  type              = "ingress"
  security_group_id = aws_security_group.alb.id
  from_port         = 80
  to_port           = 80
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  description       = "HTTP from internet"
}

resource "aws_security_group_rule" "alb_https_in" {
  type              = "ingress"
  security_group_id = aws_security_group.alb.id
  from_port         = 443
  to_port           = 443
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  description       = "HTTPS from internet"
}

# ALB egress placeholder (allow outbound) — tighten when targets are fixed
resource "aws_security_group_rule" "alb_all_out" {
  type              = "egress"
  security_group_id = aws_security_group.alb.id
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  cidr_blocks       = ["0.0.0.0/0"]
  description       = "Allow outbound from ALB (placeholder until targets exist)"
}

# ALB -> App (egress from ALB)
resource "aws_security_group_rule" "alb_to_app" {
  type                     = "egress"
  security_group_id        = aws_security_group.alb.id
  from_port                = var.app_port
  to_port                  = var.app_port
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.app.id
  description              = "ALB to App on app_port"
}

# ALB -> App (ingress on App)
resource "aws_security_group_rule" "app_from_alb" {
  type                     = "ingress"
  security_group_id        = aws_security_group.app.id
  from_port                = var.app_port
  to_port                  = var.app_port
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.alb.id
  description              = "App from ALB on app_port"
}

# App egress for HTTPS out (SSM/updates)
resource "aws_security_group_rule" "app_https_out" {
  type              = "egress"
  security_group_id = aws_security_group.app.id
  from_port         = 443
  to_port           = 443
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  description       = "Allow HTTPS outbound for SSM, updates, AWS APIs"
}
