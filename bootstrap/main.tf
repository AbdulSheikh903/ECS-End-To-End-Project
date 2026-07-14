provider "aws" {
region = "eu-west-2"
}

resource "aws_s3_bucket" "bootstrap-bucket" {
    bucket = "it-tools-bootstrap-bucket-abdulrahman-sheikh"

    lifecycle {
        prevent_destroy = true
    }
}

resource "aws_dynamodb_table" "bootstrap-dynamodb" {
    name = "it-tools-lock-table"
    billing_mode = "PAY_PER_REQUEST"
    hash_key = "LockID"

        attribute {
            name = "LockID"
            type = "S"
        }
    
        lifecycle {
        prevent_destroy = true
        }
        
}