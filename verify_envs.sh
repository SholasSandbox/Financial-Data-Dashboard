#!/usr/bin/env bash
set -euo pipefail

# Run terraform plan in dependency order, then check ALB health endpoints.
# Usage: ./verify_envs.sh [yes|no] [--init-arg <arg>]... [--plan-arg <arg>]... [plan args...]

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ $# -gt 0 && "$1" == "yes" ]]; then
  shift
fi

INIT_ARGS=()
PLAN_ARGS=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --init-arg)
      shift
      if [[ $# -eq 0 ]]; then
        echo "Missing value after --init-arg" >&2
        exit 1
      fi
      INIT_ARGS+=("$1")
      ;;
    --plan-arg)
      shift
      if [[ $# -eq 0 ]]; then
        echo "Missing value after --plan-arg" >&2
        exit 1
      fi
      PLAN_ARGS+=("$1")
      ;;
    --)
      shift
      PLAN_ARGS+=("$@")
      break
      ;;
    *)
      PLAN_ARGS+=("$1")
      ;;
  esac
  shift
done

plan_stack() {
  local dir="$1"
  shift
  local stack_args=("$@")
  local tfvars="$dir/terraform.tfvars"

  echo "==> Planning ${dir}..."
  if [[ ! -f "$tfvars" ]]; then
    echo "Missing tfvars file: $tfvars" >&2
    exit 1
  fi

  (
    cd "$dir"
    terraform init -input=false "${INIT_ARGS[@]}" >/dev/null
    terraform plan -input=false -var-file=terraform.tfvars "${stack_args[@]}" "${PLAN_ARGS[@]}"
  )
}

get_output() {
  local dir="$1"
  local name="$2"

  (cd "$dir" && terraform output -raw "$name" 2>/dev/null) || true
}

plan_stack "$ROOT/envs/foundation"
plan_stack "$ROOT/envs/persistent" "-var=enable_alb_alias=false"
plan_stack "$ROOT/envs/data"
plan_stack "$ROOT/envs/dev"

echo "==> ALB health checks..."
if ! command -v curl >/dev/null 2>&1; then
  echo "curl not found; skipping HTTP checks."
  exit 0
fi

ALB_ALIAS_FQDN="$(get_output "$ROOT/envs/persistent" "alb_alias_fqdn")"
ALB_DNS="$(get_output "$ROOT/envs/dev" "alb_dns_name")"

BASE_URL=""
if [[ -n "$ALB_ALIAS_FQDN" && "$ALB_ALIAS_FQDN" != "null" ]]; then
  BASE_URL="https://${ALB_ALIAS_FQDN}"
elif [[ -n "$ALB_DNS" && "$ALB_DNS" != "null" ]]; then
  BASE_URL="http://${ALB_DNS}"
else
  echo "No ALB DNS or alias found; skipping health checks."
  exit 0
fi

for path in /healthz /readyz; do
  code="$(curl -sS -o /dev/null -w '%{http_code}' "${BASE_URL}${path}" || true)"
  echo "${BASE_URL}${path} -> ${code}"
done

echo "==> Optional: SSM agent status check (set APP_ID to enable)..."
if [[ -n "${APP_ID:-}" ]]; then
  aws ssm send-command \
    --document-name AWS-RunShellScript \
    --targets "Key=InstanceIds,Values=$APP_ID" \
    --parameters 'commands=["sudo systemctl status amazon-ssm-agent --no-pager | head -n 20"]' \
    --output text || true
else
  echo "APP_ID not set; skipping SSM agent status check."
fi
