terraform {
  backend "s3" {
    bucket         = "analytics-tfstate-464975959576-eu-west-2"
    key            = "foundation/terraform.tfstate"
    region         = "eu-west-2"
    dynamodb_table = "analytics-terraform-locks"
    encrypt        = true
  }
}
