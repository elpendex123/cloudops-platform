terraform {
  backend "s3" {
    bucket         = "cloudops-platform-terraform-state-us-east-1"
    key            = "dev/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "cloudops-platform-terraform-locks"
    encrypt        = true
  }
}
