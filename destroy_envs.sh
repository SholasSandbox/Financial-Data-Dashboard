#!/usr/bin/env bash
set -euo pipefail

# Destroy stacks in dependency order.
# Bootstrap backend is intentionally skipped to avoid state loss.
# Usage: ./destroy_envs.sh [yes|no] [extra terraform destroy args, e.g. -lock=false]

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AUTO_APPROVE=false
if [[ $# -gt 0 && "$1" == "yes" ]]; then
  AUTO_APPROVE=true
  shift
fi

EXTRA_ARGS=("$@")
APPROVE_ARGS=()
if [[ "$AUTO_APPROVE" == "true" ]]; then
  APPROVE_ARGS+=("-auto-approve")
fi

destroy_stack() {
  local dir="$1"
  shift
  local tfvars="$dir/terraform.tfvars"
  local stack_args=("$@")

  if [[ "$dir" == "$ROOT/envs/bootstrap" ]]; then
    echo "==> Skipping ${dir} (bootstrap backend protected)."
    return 0
  fi

  echo "==> Destroying ${dir}..."
  if [[ ! -f "$tfvars" ]]; then
    echo "Missing tfvars file: $tfvars" >&2
    exit 1
  fi

  (
    cd "$dir"
    echo "    - terraform init"
    terraform init -input=false >/dev/null
    if [[ "$dir" == "$ROOT/envs/persistent" ]]; then
      mapfile -t log_resources < <(terraform state list | grep -E '^aws_s3_bucket(_public_access_block|_server_side_encryption_configuration|_ownership_controls|_policy)?\.alb_logs$' || true)
      if [[ ${#log_resources[@]} -gt 0 ]]; then
        echo "    - preserving ALB log bucket (detaching from state)"
        terraform state rm "${log_resources[@]}"
      fi
    fi
    echo "    - terraform destroy -var-file=terraform.tfvars ${APPROVE_ARGS[*]} ${stack_args[*]} ${EXTRA_ARGS[*]}"
    terraform destroy -var-file=terraform.tfvars "${APPROVE_ARGS[@]}" "${stack_args[@]}" "${EXTRA_ARGS[@]}"
  )
}

destroy_stack "$ROOT/envs/dev"
destroy_stack "$ROOT/envs/data"
destroy_stack "$ROOT/envs/persistent" "-var=enable_alb_alias=false"
destroy_stack "$ROOT/envs/foundation"

echo "==> Done. Bootstrap left intact."
