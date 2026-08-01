# ================================================================================
# String Variables
# ================================================================================
variable "project_name" {
  type    = string
  default = "it-tools"
}

variable "project_environment" {
  type    = string
  default = "production"
}

variable "region" {
  type    = string
  default = "eu-west-2"
}

variable "aws_account_id" {
  type    = string
  default = "575005867364"
}