# ================================================================================
# Backend
# ================================================================================
resource "aws_s3_bucket" "it-tools-bootstrap-bucket" {
  bucket = "it-tools-bootstrap-bucket-abdulrahman-sheikh"

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_versioning" "it-tools-bootstrap-versioning" {
  bucket = aws_s3_bucket.it-tools-bootstrap-bucket.id

  versioning_configuration {
    status = "Enabled"
  }
}

# ================================================================================
# Provider
# ================================================================================
provider "aws" {
  region = "eu-west-2"
}

