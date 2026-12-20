# AWS VPC + EC2 + ALB with Terraform

A small, reproducible AWS web stack built as a portfolio project: a VPC across two
Availability Zones, an EC2 web server running Nginx, and an Application Load
Balancer (ALB) in front of it — all defined in Terraform, with an Ansible
playbook for server configuration and CloudWatch alarms for basic monitoring.

Everything here is generic, public-cloud infrastructure code. No employer or
client information, credentials, or account identifiers are included.

## Architecture

```text
                         ┌──────────────────────── VPC 10.0.0.0/16 ────────────────────────┐
                         │                                                                  │
  Internet ── HTTP 80 ──▶│  ALB (public subnets, 2 AZs)                                     │
                         │        │  security group: 80 from 0.0.0.0/0                     │
                         │        ▼                                                         │
                         │  EC2 t3.micro + Nginx                                            │
                         │  security group: 80 only from the ALB security group             │
                         │  no SSH ingress, SSM Session Manager for administration          │
                         │                                                                  │
                         │  private subnets (2 AZs) ── optional NAT Gateway (off by default)│
                         └──────────────────────────────────────────────────────────────────┘
  CloudWatch alarms: EC2 CPU > 80% · ALB target 5xx > 0
```

## Design decisions

- **Least-privilege security groups.** The ALB accepts HTTP from the internet.
  The EC2 instance accepts HTTP *only* from the ALB's security group. There is
  no SSH rule at all; administration goes through AWS Systems Manager Session
  Manager (the instance role carries only `AmazonSSMManagedInstanceCore`).
- **NAT Gateway is a toggle, off by default.** A NAT Gateway in Tokyo costs
  about $0.062/hour (≈ $45/month plus the Elastic IP charge) even when idle.
  For a short verification run that is the single most expensive line item, so
  `enable_nat_gateway = false` (default) places the instance in a public subnet
  with the locked-down security group above. Set it to `true` to move the
  instance into a private subnet behind a NAT Gateway, the layout I would use
  for a production workload.
- **Apply, verify, destroy.** This stack is designed to be created for a
  verification session and destroyed the same day. Left running 24/7 it costs
  roughly $25–30/month without NAT and $75+/month with NAT (Tokyo region,
  approximate). A few hours of verification costs well under $1.
- **IMDSv2 required** (`http_tokens = "required"`), encrypted root volume.
- **Honest scope.** This is a single-instance demo behind an ALB, not a
  highly available production service. Production would add HTTPS with ACM,
  an Auto Scaling group across both AZs, and log shipping. The point of this
  project is clean network design, security-group discipline, cost awareness,
  and full reproducibility from code.

## What this demonstrates

- VPC design: public/private subnet separation across two AZs, route tables,
  Internet Gateway, optional NAT Gateway
- ALB + target group + health checks
- Security-group-to-security-group rules instead of CIDR-based access
- IAM instance role with a single managed policy, no access keys on the box
- Terraform variables, data sources (latest Amazon Linux 2023 AMI, AZ lookup),
  outputs, and a clean `destroy` → `apply` reproduction cycle
- Ansible configuration of Nginx (see `ansible/`)
- CloudWatch metric alarms for CPU and ALB 5xx

## Usage

Prerequisites: Terraform >= 1.5, AWS credentials configured locally
(`aws configure` or environment variables). Never commit credentials.

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # edit if needed
terraform init
terraform plan
terraform apply
```

Terraform prints `alb_dns_name`. Open `http://<alb_dns_name>` — you should see
the Nginx welcome page served by the EC2 instance through the ALB.

When you are done verifying:

```bash
terraform destroy
```

### Variables

| Variable | Default | Purpose |
|---|---|---|
| `aws_region` | `ap-northeast-1` | Region to deploy into |
| `project_name` | `portfolio-web` | Name prefix and tag value |
| `instance_type` | `t3.micro` | EC2 instance type |
| `enable_nat_gateway` | `false` | `true` = private subnet + NAT Gateway (costs ≈ $45+/month while it exists) |

## Ansible

`ansible/site.yml` installs and configures Nginx and drops a simple index page.
It is written for administration over SSM or a bastion in a real environment;
in this demo the instance also bootstraps Nginx via `user_data` so the stack
works with zero manual steps. The playbook shows the configuration-management
side of the same job.

## Verification checklist (for screenshots)

- [ ] `terraform apply` completes; `alb_dns_name` output shown
- [ ] Browser shows the Nginx page via the ALB DNS name
- [ ] Target group shows the instance as **healthy**
- [ ] Security groups show EC2 accepting 80 only from the ALB group
- [ ] CloudWatch alarms exist (CPU, ALB 5xx)
- [ ] Before publishing any screenshot: hide account ID, public IPs, and any
      personal identifiers
- [ ] `terraform destroy` run the same day
