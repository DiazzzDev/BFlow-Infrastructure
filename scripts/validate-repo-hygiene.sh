#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

failed=0

while IFS= read -r -d '' path; do
  case "$path" in
    local-files/*|*/local-files/*)
      printf 'Forbidden tracked export path: %s\n' "$path"
      failed=1
      ;;
  esac

  case "$path" in
    *.example)
      ;;
    .env|.env.*|*/.env|*/.env.*|*.env)
      printf 'Forbidden tracked environment file: %s\n' "$path"
      failed=1
      ;;
    *.tfvars|*.tfvars.json|*.auto.tfvars|*.auto.tfvars.json|*.tfstate|*.tfstate.*|*.tfplan)
      printf 'Forbidden tracked Terraform local file: %s\n' "$path"
      failed=1
      ;;
  esac
done < <(git ls-files -z)

check_ignored() {
  local path="$1"
  if ! git check-ignore --no-index -q -- "$path"; then
    printf 'Expected local-only path to be ignored: %s\n' "$path"
    failed=1
  fi
}

check_example_tracked() {
  local path="$1"
  if git check-ignore --no-index -q -- "$path"; then
    printf 'Sanitized example must remain trackable: %s\n' "$path"
    failed=1
  fi
}

check_ignored '.env'
check_ignored 'local-files/monolith/infra/config.env'
check_ignored 'templates/env/monolith/.env'
check_ignored 'templates/env/monolith/.env.local'
check_ignored 'templates/env/monolith/config.env'
check_ignored 'templates/env/mcp/.env'
check_ignored 'templates/env/mcp/mcp-cloudflare.env'
check_ignored 'stacks/ecs/production/terraform.tfvars'
check_ignored 'stacks/ecs/mcp/production/terraform.tfvars'
check_example_tracked 'templates/env/monolith/.env.example'
check_example_tracked 'templates/env/mcp/.env.example'
check_example_tracked 'stacks/ecs/production/terraform.tfvars.example'
check_example_tracked 'stacks/ecs/mcp/production/terraform.tfvars.example'

if (( failed != 0 )); then
  exit 1
fi

printf 'Repository hygiene checks passed.\n'
