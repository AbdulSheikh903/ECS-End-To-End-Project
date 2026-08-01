# ================================================================================
# Backend
# ================================================================================
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  backend "s3" {
    bucket       = "it-tools-bootstrap-bucket-abdulrahman-sheikh"
    key          = "it-tools/cicd/terraform.tfstate"
    use_lockfile = true
    region       = "eu-west-2"
  }
}

# ================================================================================
# Provider
# ================================================================================
provider "aws" {
  region = var.region
}