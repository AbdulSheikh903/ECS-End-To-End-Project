provider "aws" {
region = "eu-west-2"
}

resource "aws_s3_bucket" "bootstrap-bucket" {
    bucket = "it-tools-bootstrap-bucket-abdulrahman-sheikh"

    lifecycle {
        prevent_destroy = true
    }
}

