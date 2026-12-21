#!/usr/bin/env bash
# Run only the local provider for real. AWS uses Terraform's mock_provider.
set -euo pipefail
cd "$(dirname "$0")/../27-Terraform"
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
for module in aws local; do
  mkdir "$scratch/$module"
  cp "$module/main.tf" "$module/.terraform.lock.hcl" "$scratch/$module/"
  terraform -chdir="$scratch/$module" init -input=false -backend=false -lockfile=readonly
  terraform -chdir="$scratch/$module" validate
done
cp -R aws/tests "$scratch/aws/"
terraform -chdir="$scratch/aws" test
cd "$scratch/local"
terraform apply -input=false -auto-approve
test "$(find inventory -name '*.conf' | wc -l)" -eq 3
terraform plan -input=false -detailed-exitcode
terraform destroy -input=false -auto-approve
test "$(find inventory -name '*.conf' | wc -l)" -eq 0
