#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${repo_root}"

while IFS= read -r -d '' file; do
  jq empty "${file}"
done < <(find templates -type f -name '*.json' -print0)

while IFS= read -r -d '' file; do
  bash -n "${file}"
done < <(find scripts -type f -name '*.sh' -print0)

while IFS= read -r -d '' file; do
  node --check "${file}"
done < <(find website/assets/js -type f -name '*.js' -print0)

node --check scripts/embed-monolith.mjs
node scripts/embed-monolith.mjs --check

echo "JSON, shell, website JavaScript and diagram embed checks passed."
