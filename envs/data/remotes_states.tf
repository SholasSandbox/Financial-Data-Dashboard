data "terraform_remote_state" "foundation" {
  backend = "s3"
  config = {
    bucket = "analytics-tfstate-464975959576-eu-west-2"
    key    = "foundation/terraform.tfstate"
    region = "eu-west-2"
  }
}

data "terraform_remote_state" "persistent" {
  backend = "s3"
  config = {
    bucket = "analytics-tfstate-464975959576-eu-west-2"
    key    = "persistent/terraform.tfstate"
    region = "eu-west-2"
  }
}
