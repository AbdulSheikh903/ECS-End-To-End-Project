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

variable "email" {
  type      = string
  sensitive = true
}

variable "cloudflare_api_token" {
  type      = string
  sensitive = true
}

variable "cloudflare_zone_id" {
  type    = string
  default = "33a6293ed7366a1431cc54d8117c3167"
}