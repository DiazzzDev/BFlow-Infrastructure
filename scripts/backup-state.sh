#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 <stack-directory>" >&2
  exit 2
fi

stack_dir="$1"
if [[ ! -d "$stack_dir" ]]; then
  echo "Stack directory not found: $stack_dir" >&2
  exit 2
fi

backup_dir="${STATE_BACKUP_DIR:-./state-backups}"
mkdir -p "$backup_dir"
chmod 700 "$backup_dir"
timestamp="$(date -u +%Y%m%dT%H%M%SZ)"
stack_name="$(basename "$stack_dir")"
backup_file="$backup_dir/${stack_name}-${timestamp}.tfstate"
umask 077
terraform -chdir="$stack_dir" state pull > "$backup_file"
chmod 600 "$backup_file"
echo "State backup written to $backup_file"
