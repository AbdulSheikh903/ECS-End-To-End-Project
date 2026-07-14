terraform {
    backend "s3" {
            bucket = "it-tools-bootstrap-bucket-abdulrahman-sheikh"
            key = "it-tools/terraform.tfstate"
            region = "eu-west-2"
            use_lockfile = true

    }
}

provider "aws" {
region = "eu-west-2"
}
