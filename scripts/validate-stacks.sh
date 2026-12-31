#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
stacks=(
  "stacks/ecs/production"
  "stacks/ecs/mcp/production"
  "stacks/serverless/production"
)

for stack in "${stacks[@]}"; do
  echo "Validating ${stack}"
  terraform -chdir="${repo_root}/${stack}" fmt -check -recursive
  terraform -chdir="${repo_root}/${stack}" init -backend=false -input=false -lockfile=readonly
  terraform -chdir="${repo_root}/${stack}" validate
done

# Guard the intentionally low-cost pre-revenue ECS default and RDS opt-in.
ecs_stack="${repo_root}/stacks/ecs/production"
grep -Eq 'default[[:space:]]*=[[:space:]]*"supabase"' "${ecs_stack}/variables.tf"
for terraform_file in "${ecs_stack}/network.tf" "${ecs_stack}/storage-and-compute.tf"; do
  grep -Eq 'count[[:space:]]*=[[:space:]]*var\.db_provider[[:space:]]*==[[:space:]]*"rds"[[:space:]]*\?[[:space:]]*1[[:space:]]*:[[:space:]]*0' "${terraform_file}"
done
