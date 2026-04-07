# Terraform AWS Infrastructure

This repository contains Terraform scripts to deploy and manage AWS EC2 instances (bastion host and web server) with automated setup using `user_data` scripts.

---

## Prerequisites

- [Terraform](https://www.terraform.io/downloads.html) ≥ 1.5.x installed
- AWS CLI configured with your credentials (`aws configure`)
- Existing AWS Key Pair (replace `techcorp-key` in the Terraform script)
- Access to S3 (optional, if storing remote state)

---

## Project Structure


---

## Deployment Instructions

1. **Initialize Terraform**

```bash
terraform init

terraform plan

terraform apply

Tolulope Alegbeleye – Initial setup & Terraform scripts