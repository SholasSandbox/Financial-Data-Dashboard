locals {
  tags = {
    Project     = var.project_name
    Environment = "dev"
    ManagedBy   = "terraform"
  }
}

#############################################
# SSM Test Client (private subnet, no SSH)
#############################################

data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ssm_ec2_role" {
  name               = "${var.project_name}-ssm-ec2-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
  tags               = local.tags
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.ssm_ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ssm_ec2_profile" {
  name = "${var.project_name}-ssm-ec2-profile"
  role = aws_iam_role.ssm_ec2_role.name
}

# Amazon Linux 2023 usually has SSM Agent available by default.
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }
}

resource "aws_instance" "ssm_test_client" {
  ami                         = data.aws_ami.al2023.id
  instance_type               = "t3.micro"
  subnet_id                   = data.terraform_remote_state.foundation.outputs.private_app_subnet_ids[0]
  vpc_security_group_ids      = [data.terraform_remote_state.foundation.outputs.app_sg_id]
  iam_instance_profile        = aws_iam_instance_profile.ssm_ec2_profile.name
  associate_public_ip_address = false

  # Minimal hardening defaults for a lab
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = merge(local.tags, {
    Name = "${var.project_name}-ssm-test-client"
    Tier = "private-app"
  })
}

#############################################
# Outputs
#############################################

output "db_endpoint" {
  value       = data.terraform_remote_state.data.outputs.db_endpoint
  description = "PostgreSQL endpoint (hostname:port)"
}

output "vpc_id" {
  value       = data.terraform_remote_state.foundation.outputs.vpc_id
  description = "VPC ID"
}

output "public_subnet_ids" {
  value       = data.terraform_remote_state.foundation.outputs.public_subnet_ids
  description = "Public subnet IDs"
}

output "private_app_subnet_ids" {
  value       = data.terraform_remote_state.foundation.outputs.private_app_subnet_ids
  description = "Private app subnet IDs"
}

output "private_data_subnet_ids" {
  value       = data.terraform_remote_state.foundation.outputs.private_data_subnet_ids
  description = "Private data subnet IDs"
}

output "ssm_test_client_instance_id" {
  value       = aws_instance.ssm_test_client.id
  description = "Instance ID for SSM Session Manager access"
}
