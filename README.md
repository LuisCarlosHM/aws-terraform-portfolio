# AWS Terraform Portfolio

Production-grade AWS infrastructure built with Terraform. Modular, multi-environment, with remote state and CI/CD.

## Architecture

```
environments/
├── dev/    # Development — t3.micro, single-AZ RDS
└── prod/   # Production  — t3.small, Multi-AZ RDS, stricter lifecycle rules

modules/
├── vpc/    # VPC, public/private subnets, IGW, NAT Gateway, route tables
├── ec2/    # Launch template, security groups, IAM role (SSM access)
├── rds/    # PostgreSQL, subnet groups, parameter groups, encryption
└── s3/     # Versioning, SSE, public access block, lifecycle rules
```

## Stack

- **Terraform** >= 1.6
- **AWS Provider** ~> 5.0
- **Remote state**: S3 + DynamoDB locking
- **CI/CD**: GitHub Actions — plan on PR, apply on merge to main

## Usage

```bash
cd environments/dev
cp example.tfvars terraform.tfvars
# Edit terraform.tfvars with your values

terraform init
terraform plan -var-file="terraform.tfvars"
terraform apply -var-file="terraform.tfvars"
```

## Remote State Setup

Run the bootstrap **once** before any environment. It creates the S3 buckets and DynamoDB lock table using local state (no chicken-and-egg problem).

```bash
cd bootstrap
terraform init
terraform apply
```

This provisions:
- `tfstate-aws-portfolio-dev` — versioned, encrypted S3 bucket
- `tfstate-aws-portfolio-prod` — versioned, encrypted S3 bucket
- `tfstate-lock` — DynamoDB table for state locking (shared)

## GitHub Actions Secrets Required

| Secret | Description |
|--------|-------------|
| `AWS_ACCESS_KEY_ID` | IAM user access key |
| `AWS_SECRET_ACCESS_KEY` | IAM user secret key |
| `DB_PASSWORD` | RDS master password |
