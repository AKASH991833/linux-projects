# Terraform (Free-Tier Safe) - Real Workflow, Zero Spend

Terraform 1.17.2 installed on the Ubuntu jump host and run for real.
Full evidence: [RHEL-Test/raw/56-terraform.txt](../RHEL-Test/raw/56-terraform.txt).

## How it works

Terraform is declarative infrastructure: you write the desired state in .tf files,
`plan` shows the diff to reality, `apply` makes reality match, and the state file
remembers what Terraform owns so the next diff is exact.

### The two configs here

**1. `aws-free-tier.tf` - review-ready AWS code, validated, deliberately NOT applied.**
A free-tier-eligible EC2 (t3.micro, ap-south-1, 8GB gp3) with the cost reasoning in
comments. Proven with `terraform init` + `terraform validate` (Success! The
configuration is valid). Never applied: this is a real AWS account, free tier is
750 shared instance-hours/month that the practice VMs already consume, and a
mistake bills real money. The project rule is zero spend, so this file is the
*code* half of the skill, proven valid - the *apply* half is proven for free below.

**2. `local-demo-main.tf` - the full Terraform workflow executed for real, for free.**
The `hashicorp/local` provider creates actual local files - no cloud, no credentials,
no cost. Live run captured:
- `terraform plan` -> "Plan: 3 to add, 0 to change, 0 to destroy"
- `terraform apply` -> 3 real inventory files created (web-node-1-1..3.conf)
- `terraform state list` -> the 3 resources Terraform now tracks
- `terraform plan -var="server_count=4"` -> declarative diff: exactly 1 to add
- `terraform destroy` -> clean teardown, all 3 removed

### The workflow (the part interviews ask about)
```
terraform init       # download providers, set up the backend
terraform fmt        # canonical formatting
terraform validate   # syntax + internal consistency, no cloud needed
terraform plan       # read-only diff of desired vs actual state
terraform apply      # converge reality to the code
terraform destroy    # remove everything the config owns
```

## Why not `terraform apply` on AWS?
Same rule as everywhere in this repo: free only, no card, no charge. The AWS config
is written to be apply-ready (pin a real free-tier AMI id, check remaining free-tier
hours, then apply), and the exact same workflow is demonstrated end-to-end on the
local provider. Nothing here guesses at his bill.
