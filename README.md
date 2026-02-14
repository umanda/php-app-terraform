# Laravel 12 + Docker + Terraform (EC2 Free Tier)

This project contains:
- Laravel 12 app
- `hello world` endpoint at `/`
- Dockerized stack: `app` (PHP-FPM), `nginx`, `mysql`
- Terraform IaC to deploy on AWS EC2 using free-tier eligible resources
- Public URL uses EC2 public DNS (no custom domain)

## 1. Run Locally with Docker (Dev Autosync)

If you already started containers with only `docker-compose.yml`, switch once:

```bash
docker compose down
docker compose -f docker-compose.yml -f docker-compose.dev.yml up -d --build
```

Normal local start:

```bash
docker compose -f docker-compose.yml -f docker-compose.dev.yml up -d --build
```

Rebuild only the app service:

```bash
docker compose -f docker-compose.yml -f docker-compose.dev.yml up -d --build app
```

Open:
- `http://localhost`

Expected response:
- `hello world`

Stop:

```bash
docker compose -f docker-compose.yml -f docker-compose.dev.yml down
```

For local development, code changes sync automatically via bind mounts.

Quick logs check:

```bash
docker logs --tail 200 laravel-app || true
```

Optional (base only, no autosync):

```bash
docker compose up -d --build
```

## 2. AWS Prerequisites

- AWS account with free-tier eligibility
- Existing EC2 key pair in target region
- AWS credentials configured locally (`aws configure`)
- Ports:
  - `80` open to internet
  - `22` open to your IP (recommended)

## 3. Deploy to EC2 with Terraform

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and set:
- `key_name`
- `private_key_path`
- `allowed_ssh_cidr` (prefer your IP/CIDR instead of `0.0.0.0/0`)

Create and verify an EC2 key pair (example: `us-west-1`):

```bash
aws ec2 describe-key-pairs --region us-west-1

aws ec2 create-key-pair \
  --region us-west-1 \
  --key-name terraform-key \
  --query 'KeyMaterial' \
  --output text > terraform-key.pem

aws ec2 describe-key-pairs \
  --region us-west-1 \
  --key-names terraform-key
```

Then set `terraform/terraform.tfvars`:

```hcl
aws_region       = "us-west-1"
instance_type    = "t3.micro"
key_name         = "terraform-key"
private_key_path = "/absolute/path/to/terraform-key.pem"
allowed_ssh_cidr = "0.0.0.0/0"
```

Initialize and deploy:

```bash
terraform init
terraform apply
```

Terraform output includes:
- `app_url`
- `ec2_public_dns`
- `ec2_public_ip`
- `ssh_command`

Open `app_url` in browser. You should see `hello world`.

## 4. Destroy Everything

```bash
cd terraform
terraform destroy
```

This removes EC2 and related security group.

## Notes

- MySQL runs in Docker on the same EC2 instance.
- Instance uses Amazon Linux 2023 AMI and free-tier-friendly defaults.
- Root EBS is 8 GB (`gp3`).
- EC2/Terraform deployment uses `docker-compose.yml` (base) only.
