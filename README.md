# AWS Terraform Portfolio

Production-grade AWS infrastructure as code. Multi-environment, fully modular, with remote state management and a CI/CD pipeline that plans on PRs and applies on demand.

## Architecture

```
                        ┌─────────────────────────────────────┐
                        │              AWS VPC                 │
                        │  ┌─────────────┐  ┌──────────────┐  │
                        │  │  Public     │  │  Private     │  │
                        │  │  Subnets    │  │  Subnets     │  │
    Internet ──── IGW ──┼──│  (AZ-a/b)  │  │  (AZ-a/b)   │  │
                        │  └──────┬──────┘  └──────┬───────┘  │
                        │         │                 │          │
                        │       NAT GW          EC2 + RDS      │
                        └─────────────────────────────────────┘

    Remote State: S3 (versioned, encrypted) + DynamoDB (locking)
    CI/CD:        GitHub Actions — plan on PR, apply on workflow_dispatch
```

## Modules

| Module | Resources created |
|--------|-------------------|
| `vpc`  | VPC, public/private subnets (multi-AZ), IGW, NAT Gateway, route tables |
| `ec2`  | Launch template, security group (dynamic ingress rules), IAM role + instance profile (SSM) |
| `rds`  | PostgreSQL 15, subnet group, parameter group (`log_connections`), storage encryption |
| `s3`   | Bucket, versioning, SSE-S3, public access block, configurable lifecycle rules |

## Environments

| Setting | `dev` | `prod` |
|---------|-------|--------|
| EC2 instance type | `t3.micro` | `t3.small` |
| RDS instance class | `db.t3.micro` | `db.t3.small` |
| RDS Multi-AZ | No | Yes |
| Final snapshot on destroy | Skipped | Taken |
| S3 lifecycle | 90d → Glacier | 30d → Standard-IA, 90d → Glacier |
| HTTPS ingress | No | Yes (port 443 open) |

## Security design

- EC2 instances have **no hardcoded credentials** — IAM role with SSM policy enables shell access without SSH keys or open port 22
- RDS lives in **private subnets only**, accessible only from the EC2 security group
- RDS storage is **encrypted at rest** (`storage_encrypted = true`)
- S3 buckets have **SSE-S3 encryption** and all public access blocked by default
- DB password is passed as a `sensitive` variable, never logged by Terraform
- Remote state buckets are **versioned and encrypted**; DynamoDB prevents concurrent applies

## CI/CD

**On every PR → `main`**: both `dev` and `prod` environments run `terraform init → validate → plan` in parallel via a matrix strategy. Plan output is visible in the PR.

**On demand** (manual dispatch): `terraform apply` runs against the selected environment after a GitHub Actions environment approval gate.

## Getting started

### 1. Bootstrap remote state (once)

```bash
cd bootstrap
terraform init
terraform apply
```

This creates two versioned S3 buckets (`tfstate-aws-portfolio-dev`, `tfstate-aws-portfolio-prod`) and a shared DynamoDB lock table — all using local state so there's no chicken-and-egg problem.

### 2. Deploy an environment

```bash
cd environments/dev
cp example.tfvars terraform.tfvars
# Fill in: aws_region, ami_id, db_name, db_username, db_password

terraform init
terraform plan  -var-file="terraform.tfvars"
terraform apply -var-file="terraform.tfvars"
```

### Required GitHub Actions secrets

| Secret | Description |
|--------|-------------|
| `AWS_ACCESS_KEY_ID` | IAM user with permissions to manage VPC, EC2, RDS, S3 |
| `AWS_SECRET_ACCESS_KEY` | Corresponding secret key |
| `DB_PASSWORD` | RDS master password (never stored in tfvars) |

## Project structure

```
aws-terraform-portfolio/
├── bootstrap/              # One-time remote state setup
├── environments/
│   ├── dev/                # Dev — cost-optimized, single-AZ
│   └── prod/               # Prod — HA, encrypted, stricter policies
├── modules/
│   ├── vpc/
│   ├── ec2/
│   ├── rds/
│   └── s3/
└── .github/workflows/
    ├── terraform-plan.yml  # Runs on PRs
    └── terraform-apply.yml # Runs on demand
```
