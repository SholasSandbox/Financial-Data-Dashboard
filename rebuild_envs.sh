#!/usr/bin/env bash
set -euo pipefail

# Rebuild stacks in order with plan before apply, then validate ALB health.
# Usage: ./rebuild_envs.sh [yes|no] [--init-arg <arg>]... [--plan-arg <arg>]... [--apply-arg <arg>]...

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AUTO_APPROVE=false
if [[ $# -gt 0 && "$1" == "yes" ]]; then
  AUTO_APPROVE=true
  shift
fi

INIT_ARGS=()
PLAN_ARGS=()
APPLY_ARGS=()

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
    --apply-arg)
      shift
      if [[ $# -eq 0 ]]; then
        echo "Missing value after --apply-arg" >&2
        exit 1
      fi
      APPLY_ARGS+=("$1")
      ;;
    --)
      shift
      PLAN_ARGS+=("$@")
      APPLY_ARGS+=("$@")
      break
      ;;
    *)
      PLAN_ARGS+=("$1")
      APPLY_ARGS+=("$1")
      ;;
  esac
  shift
done

plan_apply_stack() {
  local dir="$1"
  shift
  local extra_args=("$@")
  local tfvars="$dir/terraform.tfvars"
  local plan_out="$dir/.rebuild.plan.txt"

  echo "==> Planning ${dir}..."
  if [[ ! -f "$tfvars" ]]; then
    echo "Missing tfvars file: $tfvars" >&2
    exit 1
  fi

  (
    cd "$dir"
    echo "+ terraform init -input=false ${INIT_ARGS[*]}"
    terraform init -input=false "${INIT_ARGS[@]}"
    echo "+ terraform plan -input=false -var-file=terraform.tfvars ${extra_args[*]} ${PLAN_ARGS[*]} > ${plan_out}"
    terraform plan -input=false -var-file=terraform.tfvars "${extra_args[@]}" "${PLAN_ARGS[@]}" > "${plan_out}"
    echo "  Plan saved to ${plan_out}"
    if [[ "$AUTO_APPROVE" == "true" ]]; then
      echo "+ terraform apply -input=false -auto-approve -var-file=terraform.tfvars ${extra_args[*]} ${APPLY_ARGS[*]}"
      terraform apply -input=false -auto-approve -var-file=terraform.tfvars "${extra_args[@]}" "${APPLY_ARGS[@]}"
    else
      echo "+ terraform apply -input=false -var-file=terraform.tfvars ${extra_args[*]} ${APPLY_ARGS[*]}"
      terraform apply -input=false -var-file=terraform.tfvars "${extra_args[@]}" "${APPLY_ARGS[@]}"
    fi
  )
}

REGION="${AWS_REGION:-eu-west-2}"

plan_apply_stack "$ROOT/envs/foundation"
plan_apply_stack "$ROOT/envs/persistent" -var="enable_alb_alias=false"
plan_apply_stack "$ROOT/envs/data"
plan_apply_stack "$ROOT/envs/dev"

echo "==> Validate target health and HTTPS..."
TG_ARN="$(cd "$ROOT/envs/dev" && terraform output -raw module_app_target_group_arn)"
echo "+ aws elbv2 describe-target-health --target-group-arn ${TG_ARN} --region ${REGION}"
aws elbv2 describe-target-health --target-group-arn "$TG_ARN" --region "$REGION"

ALB_DNS="$(cd "$ROOT/envs/dev" && terraform output -raw alb_dns_name)"
echo "+ aws elbv2 describe-load-balancers --region ${REGION} --query \"LoadBalancers[?DNSName=='${ALB_DNS}'].LoadBalancerArn | [0]\" --output text"
ALB_ARN="$(aws elbv2 describe-load-balancers \
  --region "$REGION" \
  --query "LoadBalancers[?DNSName=='${ALB_DNS}'].LoadBalancerArn | [0]" \
  --output text)"
echo "+ aws elbv2 describe-listeners --load-balancer-arn ${ALB_ARN} --region ${REGION} --query 'Listeners[?Port==`443`].ListenerArn | [0]' --output text"
LISTENER_ARN="$(aws elbv2 describe-listeners \
  --load-balancer-arn "$ALB_ARN" \
  --region "$REGION" \
  --query 'Listeners[?Port==`443`].ListenerArn | [0]' \
  --output text)"

if [[ -z "$LISTENER_ARN" || "$LISTENER_ARN" == "None" ]]; then
  echo "HTTPS listener not found on ALB."
else
  echo "HTTPS listener found: $LISTENER_ARN"
fi

echo "+ curl -k -sS -o /dev/null -w '%{http_code}' https://${ALB_DNS}/healthz"
HTTP_CODE="$(curl -k -sS -o /dev/null -w '%{http_code}' "https://${ALB_DNS}/healthz" || true)"
echo "https://${ALB_DNS}/healthz -> ${HTTP_CODE}"

plan_apply_stack "$ROOT/envs/persistent" -var="enable_alb_alias=true"
