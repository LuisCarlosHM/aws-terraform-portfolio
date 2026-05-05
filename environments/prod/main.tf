terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket         = "tfstate-aws-portfolio-prod"
    key            = "prod/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "tfstate-lock"
    encrypt        = true
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.common_tags
  }
}

locals {
  env         = "prod"
  common_tags = {
    Project     = "aws-terraform-portfolio"
    Environment = local.env
    ManagedBy   = "terraform"
  }
}

module "vpc" {
  source = "../../modules/vpc"

  name                 = "${local.env}-portfolio"
  cidr_block           = "10.1.0.0/16"
  public_subnet_cidrs  = ["10.1.1.0/24", "10.1.2.0/24"]
  private_subnet_cidrs = ["10.1.11.0/24", "10.1.12.0/24"]
  availability_zones   = ["us-east-1a", "us-east-1b"]
  tags                 = local.common_tags
}

module "ec2" {
  source = "../../modules/ec2"

  name          = "${local.env}-app"
  vpc_id        = module.vpc.vpc_id
  ami_id        = var.ami_id
  instance_type = "t3.small"
  ingress_rules = [
    {
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    },
    {
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  ]
  tags = local.common_tags
}

module "rds" {
  source = "../../modules/rds"

  name                       = "${local.env}-db"
  vpc_id                     = module.vpc.vpc_id
  subnet_ids                 = module.vpc.private_subnet_ids
  allowed_security_group_ids = [module.ec2.security_group_id]
  db_name                    = var.db_name
  db_username                = var.db_username
  db_password                = var.db_password
  instance_class             = "db.t3.small"
  multi_az                   = true
  skip_final_snapshot        = false
  tags                       = local.common_tags
}

module "s3" {
  source = "../../modules/s3"

  bucket_name = "aws-portfolio-${local.env}-assets"
  lifecycle_rules = [
    {
      id              = "archive-old-objects"
      transition_days = 30
      storage_class   = "STANDARD_IA"
    },
    {
      id              = "glacier-archive"
      transition_days = 90
      storage_class   = "GLACIER"
    }
  ]
  tags = local.common_tags
}
