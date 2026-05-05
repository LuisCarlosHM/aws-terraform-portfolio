variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "ami_id" {
  description = "AMI ID for EC2 (Amazon Linux 2023)"
  type        = string
}

variable "db_name" {
  type    = string
  default = "portfoliodb"
}

variable "db_username" {
  type    = string
  default = "admin"
}

variable "db_password" {
  type      = string
  sensitive = true
}
