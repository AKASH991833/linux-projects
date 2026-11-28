# AWS free-tier EC2 example - VALIDATED BUT NEVER APPLIED in this repo.
# Why: this is a real AWS account. `terraform apply` would create a real
# instance; free tier covers 750 hrs/month of t2.micro/t3.micro, but only
# with the right AMI, region and settings - and mistakes bill real money.
# The rule for this project: zero spend, no card, no charge. So this file
# is review-ready code proven with `terraform validate`, not a live apply.

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "ap-south-1" # Mumbai - matches the existing practice VMs
}

# Free-tier-eligible: t3.micro is free-tier in ap-south-1 (750 hrs/month
# shared across ALL instances - the existing VMs already consume hours,
# so even this would need a hours check before any real apply).
resource "aws_instance" "free_tier_example" {
  # AMI must be free-tier eligible; this is the RHEL 9 AMI family pattern.
  # Pin an exact free-tier AMI id before any real use.
  ami           = "ami-0example000000000" # placeholder - pin real free-tier AMI
  instance_type = "t3.micro"

  root_block_device {
    volume_size = 8 # 8GB gp3 - within the 30GB free-tier EBS allowance
    volume_type = "gp3"
  }

  tags = {
    Name      = "tf-free-tier-example"
    ManagedBy = "terraform"
    CostGuard = "free-tier-only"
  }
}
