# ================================================================================
# Backend
# ================================================================================
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }

    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket       = "it-tools-bootstrap-bucket-abdulrahman-sheikh"
    key          = "it-tools/terraform.tfstate"
    region       = "eu-west-2"
    use_lockfile = true

  }
}

# ================================================================================
# Provider
# ================================================================================
provider "aws" {
  region = var.region
}

provider "cloudflare" {
  api_token = var.cloudflare_api_token
}