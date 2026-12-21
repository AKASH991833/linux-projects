# Terraform lab

Local and AWS configurations are isolated in different working directories.
This prevents a local exercise from applying the AWS example. Each module has
a provider lockfile. CI uses Terraform 1.10.5.

## Test without AWS credentials

From the project root run `bash tests/terraform.sh`. The test downloads the locked
providers in a temporary directory, validates both modules, checks three mocked
AWS cases and then creates three **real local inventory files**, checks for an
empty second plan and destroys the temporary resources. No AWS network API or
account is required. Provider installation needs internet.

- [Local module](local/main.tf) and [original local trace](../RHEL-Test/raw/56-terraform.txt)
- [AWS module](aws/main.tf) and [mock tests](aws/tests/guard.tftest.hcl)

## Optional AWS environment

Live EC2 is outside the zero-spend lab. The module requires an existing private
subnet in ap-south-1 and an approved compatible x86_64 AMI that fits on 12 GiB.
No AMI or credentials are bundled. It defaults to denying resource creation.
Any real deployment would require setting allow_billable_resources to true,
reviewing a saved plan and paying for applicable usage. The security group starts
with no ingress or egress. There is no public IPv4 or login key. This is an
isolated provisioning exercise, separate from the reachable two-host lab.

Store state securely. If you separately provision a real environment, review
and run the destroy plan from the same AWS module and check for remaining
volumes. Never commit credentials, variable files, plans or state.
