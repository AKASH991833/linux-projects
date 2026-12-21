# Optional, billable deployment. No public IP, inbound rules or SSH key.
terraform {
  required_version = ">= 1.7.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "ap-south-1"
}

variable "ami_id" {
  type = string
  validation {
    condition     = can(regex("^ami-[0-9a-f]{17}$", var.ami_id))
    error_message = "Specify a reviewed Mumbai x86_64 AMI ID."
  }
}

variable "subnet_id" {
  type = string
  validation {
    condition     = can(regex("^subnet-[0-9a-f]{17}$", var.subnet_id))
    error_message = "Use the private lab subnet ID."
  }
}

variable "allow_billable_resources" {
  type    = bool
  default = false
}

data "aws_subnet" "lab" {
  id = var.subnet_id
}

resource "aws_security_group" "lab" {
  lifecycle {
    precondition {
      condition     = var.allow_billable_resources
      error_message = "AWS deployment is disabled by default."
    }
  }
  name_prefix = "abc-isolated-"
  description = "Private test instance. No ingress or egress by default."
  vpc_id      = data.aws_subnet.lab.vpc_id
  ingress     = []
  egress      = []
}

resource "aws_instance" "lab" {
  ami                         = var.ami_id
  instance_type               = "t3.micro"
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [aws_security_group.lab.id]
  associate_public_ip_address = false
  metadata_options {
    http_tokens = "required"
  }
  root_block_device {
    volume_size           = 12
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }
  tags = { Name = "abc-private-lab", ManagedBy = "Terraform" }
}

output "instance_id" {
  value = aws_instance.lab.id
}
