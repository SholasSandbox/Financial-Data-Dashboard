data "terraform_remote_state" "foundation" {
  backend = "s3"
  config = {
    bucket = "analytics-tfstate-464975959576-eu-west-2"
    key    = "foundation/terraform.tfstate"
    region = "eu-west-2"
  }
}

data "terraform_remote_state" "data" {
  backend = "s3"
  config = {
    bucket = "analytics-tfstate-464975959576-eu-west-2"
    key    = "data/terraform.tfstate"
    region = "eu-west-2"
  }
}

data "terraform_remote_state" "persistent" {
  count   = var.enable_https || var.enable_alb_access_logs ? 1 : 0
  backend = "s3"
  config = {
    bucket = "analytics-tfstate-464975959576-eu-west-2"
    key    = "persistent/terraform.tfstate"
    region = "eu-west-2"
  }
}
