mock_provider "aws" {}
variables {
  ami_id    = "ami-0123456789abcdef0"
  subnet_id = "subnet-0123456789abcdef0"
}

run "deny_implicit_cost" {
  command         = plan
  expect_failures = [aws_security_group.lab]
}

run "reject_placeholder" {
  command = plan
  variables {
    ami_id                   = "ami-placeholder"
    allow_billable_resources = true
  }
  expect_failures = [var.ami_id]
}

run "isolated_instance" {
  command = apply
  variables {
    allow_billable_resources = true
  }
  assert {
    condition     = !aws_instance.lab.associate_public_ip_address && aws_instance.lab.root_block_device[0].encrypted && aws_instance.lab.metadata_options[0].http_tokens == "required"
    error_message = "Instance defaults changed."
  }
  assert {
    condition     = length(aws_security_group.lab.ingress) == 0 && length(aws_security_group.lab.egress) == 0
    error_message = "Lab must start isolated."
  }
}
