
#############################################
# VPC
#############################################

resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(var.tags, {
    Name = "${var.name}-vpc"
  })
}

#############################################
# Internet Gateway (public internet access)
#############################################

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.name}-igw"
  })
}

#############################################
# Public subnets (one per AZ)
#############################################

resource "aws_subnet" "public" {
  for_each = {
    for idx, az in var.azs : idx => {
      az   = az
      cidr = var.public_subnet_cidrs[idx]
    }
  }

  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = true

  tags = merge(var.tags, {
    Name = "${var.name}-public-${each.value.az}"
    Tier = "public"
  })
}

#############################################
# Private app subnets (one per AZ)
#############################################

resource "aws_subnet" "private_app" {
  for_each = {
    for idx, az in var.azs : idx => {
      az   = az
      cidr = var.private_app_subnet_cidrs[idx]
    }
  }

  vpc_id            = aws_vpc.this.id
  cidr_block        = each.value.cidr
  availability_zone = each.value.az

  tags = merge(var.tags, {
    Name = "${var.name}-private-app-${each.value.az}"
    Tier = "private-app"
  })
}

#############################################
# Route table for public subnets (0.0.0.0/0 -> IGW)
#############################################

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = merge(var.tags, {
    Name = "${var.name}-public-rt"
  })
}

resource "aws_route_table_association" "public" {
  for_each       = aws_subnet.public
  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

#############################################
# NAT Gateway (single NAT for dev to save cost)
# - placed in the first public subnet
# - private app subnets route outbound internet via NAT
#############################################

locals {
  nat_az_index = 0
}

resource "aws_eip" "nat" {
  count  = var.enable_nat_gateway ? 1 : 0
  domain = "vpc"

  tags = merge(var.tags, {
    Name = "${var.name}-nat-eip"
  })
}

resource "aws_nat_gateway" "this" {
  count         = var.enable_nat_gateway ? 1 : 0
  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.public[tostring(local.nat_az_index)].id

  tags = merge(var.tags, {
    Name = "${var.name}-nat-gw"
  })

  depends_on = [aws_internet_gateway.this]
}

#############################################
# Route table for private app subnets (0.0.0.0/0 -> NAT)
#############################################

resource "aws_route_table" "private_app" {
  vpc_id = aws_vpc.this.id

  dynamic "route" {
    for_each = var.enable_nat_gateway ? [1] : []
    content {
      cidr_block     = "0.0.0.0/0"
      nat_gateway_id = aws_nat_gateway.this[0].id
    }
  }

  tags = merge(var.tags, {
    Name = "${var.name}-private-app-rt"
  })
}

resource "aws_route_table_association" "private_app" {
  for_each       = aws_subnet.private_app
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private_app.id
}

#############################################
# Private data subnets (one per AZ)
# Intended for RDS/ElastiCache etc.
#############################################

resource "aws_subnet" "private_data" {
  for_each = length(var.private_data_subnet_cidrs) == 0 ? {} : {
    for idx, az in var.azs : idx => {
      az   = az
      cidr = var.private_data_subnet_cidrs[idx]
    }
  }

  vpc_id            = aws_vpc.this.id
  cidr_block        = each.value.cidr
  availability_zone = each.value.az

  tags = merge(var.tags, {
    Name = "${var.name}-private-data-${each.value.az}"
    Tier = "private-data"
  })
}

#############################################
# Private data route table
# No default route to NAT/IGW (keeps DB tier isolated)
#############################################

resource "aws_route_table" "private_data" {
  count  = length(var.private_data_subnet_cidrs) == 0 ? 0 : 1
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.name}-private-data-rt"
  })
}

resource "aws_route_table_association" "private_data" {
  for_each       = aws_subnet.private_data
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private_data[0].id
}
