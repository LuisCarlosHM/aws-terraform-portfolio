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

Before first apply, bootstrap the S3 backend manually:

```bash
aws s3api create-bucket --bucket tfstate-aws-portfolio-dev --region us-east-1
aws s3api put-bucket-versioning --bucket tfstate-aws-portfolio-dev \
  --versioning-configuration Status=Enabled
aws dynamodb create-table --table-name tfstate-lock \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST
```

## GitHub Actions Secrets Required

| Secret | Description |
|--------|-------------|
| `AWS_ACCESS_KEY_ID` | IAM user access key |
| `AWS_SECRET_ACCESS_KEY` | IAM user secret key |
| `DB_PASSWORD` | RDS master password |
