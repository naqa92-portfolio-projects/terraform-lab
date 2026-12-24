#!/usr/bin/env bash
set -euo pipefail

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp public/index.html "$work/source.html"
cd "$work"
export TF_DATA_DIR="$work/.terraform" TF_WORKSPACE=default
cat > main.tf <<'EOF'
terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "2.9.1"
    }
  }
}

resource "local_file" "index" {
  filename = "index.html"
  source   = "source.html"
}
EOF

terraform fmt -check
terraform init -input=false -no-color
terraform validate
terraform plan -input=false -out=initial.tfplan
terraform apply -input=false initial.tfplan
terraform plan -input=false -detailed-exitcode
terraform state pull > backup.tfstate
mv terraform.tfstate missing.tfstate
cmp source.html index.html
echo "Panne volontaire : page intacte, state absent."
status=0
terraform plan -input=false -detailed-exitcode -no-color > missing.plan || status=$?
cat missing.plan
[[ $status == 2 ]] && grep -Fq 'Plan: 1 to add, 0 to change, 0 to destroy' missing.plan || {
  echo "Plan inattendu après perte du state (code $status)" >&2
  exit 1
}

terraform state push backup.tfstate
terraform state list | grep -Fx local_file.index
terraform plan -input=false -detailed-exitcode
cmp source.html index.html
echo "State restauré, page inchangée."
