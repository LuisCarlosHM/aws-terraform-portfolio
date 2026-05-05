terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  # Intentionally local state — this runs once to create the remote backends
}

provider "aws" {
  region = var.aws_region
}

locals {
  environments = ["dev", "prod"]
}

# --- S3 buckets (one per environment) ---

resource "aws_s3_bucket" "tfstate" {
  for_each = toset(local.environments)
  bucket   = "tfstate-aws-portfolio-${each.key}"

  tags = {
    Project   = "aws-terraform-portfolio"
    ManagedBy = "terraform"
    Purpose   = "remote-state"
  }
}

resource "aws_s3_bucket_versioning" "tfstate" {
  for_each = aws_s3_bucket.tfstate
  bucket   = each.value.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "tfstate" {
  for_each = aws_s3_bucket.tfstate
  bucket   = each.value.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "tfstate" {
  for_each                = aws_s3_bucket.tfstate
  bucket                  = each.value.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# --- DynamoDB table for state locking (shared across environments) ---

resource "aws_dynamodb_table" "tfstate_lock" {
  name         = "tfstate-lock"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }

  tags = {
    Project   = "aws-terraform-portfolio"
    ManagedBy = "terraform"
    Purpose   = "state-locking"
  }
}
