#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
stacks=(
  "stacks/ecs/production"
  "stacks/ecs/mcp/production"
  "stacks/serverless/production"
  "stacks/serverless/mcp/production"
)

serverless_stack="${repo_root}/stacks/serverless/production"
serverless_dist="${repo_root}/stacks/serverless/dist"
created_placeholders=()
created_dist_dir=false

cleanup_validate_placeholders() {
  if ((${#created_placeholders[@]} > 0)); then
    rm -f -- "${created_placeholders[@]}"
    created_placeholders=()
  fi

  if [[ "${created_dist_dir}" == true ]]; then
    rmdir "${serverless_dist}" 2>/dev/null || true
    created_dist_dir=false
  fi
}

trap cleanup_validate_placeholders EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

create_validate_placeholders() {
  local zip_ref zip_file
  local zip_refs=()

  # Terraform validate hashes configured Lambda ZIP paths but does not inspect
  # or deploy their contents. Keep generated placeholders scoped to validate.
  mapfile -t zip_refs < <(
    grep -hoE '\.\./dist/[[:alnum:]_.-]+\.zip' "${serverless_stack}"/*.tf | sort -u
  )

  if ((${#zip_refs[@]} == 0)); then
    return
  fi

  if [[ ! -d "${serverless_dist}" ]]; then
    mkdir -p "${serverless_dist}"
    created_dist_dir=true
  fi

  for zip_ref in "${zip_refs[@]}"; do
    zip_file="${serverless_dist}/${zip_ref##*/}"
    if [[ -e "${zip_file}" || -L "${zip_file}" ]]; then
      continue
    fi

    created_placeholders+=("${zip_file}")
    python3 - "${zip_file}" <<'PY'
import sys
import zipfile

with zipfile.ZipFile(sys.argv[1], "w") as archive:
    archive.writestr("validate-placeholder.txt", "Validation-only placeholder; never deploy.")
PY
  done
}

for stack in "${stacks[@]}"; do
  echo "Validating ${stack}"
  terraform -chdir="${repo_root}/${stack}" fmt -check -recursive
  terraform -chdir="${repo_root}/${stack}" init -backend=false -input=false -lockfile=readonly

  if [[ "${stack}" == "stacks/serverless/production" ]]; then
    create_validate_placeholders
  fi

  terraform -chdir="${repo_root}/${stack}" validate

  if [[ "${stack}" == "stacks/serverless/production" ]]; then
    cleanup_validate_placeholders
  fi
done

# Guard the intentionally low-cost pre-revenue ECS default and RDS opt-in.
ecs_stack="${repo_root}/stacks/ecs/production"
grep -Eq 'default[[:space:]]*=[[:space:]]*"supabase"' "${ecs_stack}/variables.tf"
for terraform_file in "${ecs_stack}/network.tf" "${ecs_stack}/storage-and-compute.tf"; do
  grep -Eq 'count[[:space:]]*=[[:space:]]*var\.db_provider[[:space:]]*==[[:space:]]*"rds"[[:space:]]*\?[[:space:]]*1[[:space:]]*:[[:space:]]*0' "${terraform_file}"
done
