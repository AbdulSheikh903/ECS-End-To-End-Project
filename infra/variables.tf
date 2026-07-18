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

variable "zone_a" {
  type    = string
  default = "eu-west-2a"
}

variable "zone_b" {
  type    = string
  default = "eu-west-2b"
}