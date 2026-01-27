# VPC Analytics App - Current Status

This document summarizes the current state of the Terraform-managed analytics app and the latest DB secrets changes.

## High-level architecture
- ALB -> ASG (FastAPI app on EC2) -> RDS Postgres.
- App runs in private subnets; ALB in public subnets.
- Secrets Manager is used for DB credentials at runtime.
- ALB access logs are stored in an S3 bucket managed by the persistent stack.

## Stacks and responsibilities
- envs/foundation: VPC, subnets, route tables, IGW, NAT (toggle), security groups + rules, VPC endpoints (interface + S3 gateway).
- envs/persistent: Secrets Manager (legacy DB secret), ACM + Route53, ALB logs bucket + policy/encryption, ALB alias toggle.
- envs/data: RDS Postgres (managed master password enabled).
- envs/dev: ALB, ASG, app launch template, alarms/notifications.

## Exact resource names (Terraform)
### envs/bootstrap
- aws_s3_bucket.tf_state
- aws_s3_bucket_public_access_block.tf_state
- aws_s3_bucket_versioning.tf_state
- aws_s3_bucket_server_side_encryption_configuration.tf_state
- aws_s3_bucket_ownership_controls.tf_state
- aws_dynamodb_table.tf_locks

### envs/foundation (modules)
- module.vpc.aws_vpc.this
- module.vpc.aws_internet_gateway.this
- module.vpc.aws_subnet.public
- module.vpc.aws_subnet.private_app
- module.vpc.aws_subnet.private_data
- module.vpc.aws_route_table.public
- module.vpc.aws_route_table.private_app
- module.vpc.aws_route_table.private_data
- module.vpc.aws_route_table_association.public
- module.vpc.aws_route_table_association.private_app
- module.vpc.aws_route_table_association.private_data
- module.vpc.aws_eip.nat
- module.vpc.aws_nat_gateway.this
- module.security_groups.aws_security_group.alb
- module.security_groups.aws_security_group.app
- module.security_groups.aws_security_group.db
- module.security_groups.aws_security_group_rule.alb_http_in
- module.security_groups.aws_security_group_rule.alb_https_in
- module.security_groups.aws_security_group_rule.alb_all_out
- module.security_groups.aws_security_group_rule.alb_to_app
- module.security_groups.aws_security_group_rule.app_from_alb
- module.security_groups.aws_security_group_rule.app_https_out
- module.security_groups.aws_security_group_rule.app_to_db_postgres_ingress
- module.security_groups.aws_security_group_rule.app_to_db_postgres_egress
- aws_security_group.vpc_endpoints
- aws_vpc_endpoint.ssm
- aws_vpc_endpoint.ssmmessages
- aws_vpc_endpoint.ec2messages
- aws_vpc_endpoint.secretsmanager
- aws_vpc_endpoint.s3

### envs/persistent
- aws_secretsmanager_secret.db
- aws_acm_certificate.alb
- aws_route53_record.alb_validation
- aws_acm_certificate_validation.alb
- aws_route53_record.alb_alias
- aws_s3_bucket.alb_logs
- aws_s3_bucket_public_access_block.alb_logs
- aws_s3_bucket_server_side_encryption_configuration.alb_logs
- aws_s3_bucket_ownership_controls.alb_logs
- aws_s3_bucket_policy.alb_logs

### envs/data (module)
- module.rds_postgres.aws_db_subnet_group.this
- module.rds_postgres.aws_db_instance.this

### envs/dev
- module.app.aws_lb.this
- module.app.aws_lb_target_group.app
- module.app.aws_lb_listener.http_forward
- module.app.aws_lb_listener.http_redirect
- module.app.aws_lb_listener.https
- module.app.aws_launch_template.app
- module.app.aws_autoscaling_group.app
- aws_iam_role.ssm_ec2_role
- aws_iam_role_policy_attachment.ssm_core
- aws_iam_instance_profile.ssm_ec2_profile
- aws_instance.ssm_test_client
- aws_iam_policy.app_read_db_secret
- aws_iam_role_policy_attachment.attach_app_read_db_secret
- aws_cloudwatch_metric_alarm.tg_unhealthy_hosts
- aws_cloudwatch_metric_alarm.alb_5xx
- aws_cloudwatch_metric_alarm.tg_5xx
- aws_cloudwatch_metric_alarm.alb_latency_p95
- aws_sns_topic.alarms
- aws_sns_topic_policy.alarms
- aws_sns_topic_subscription.alarms_email

## Current configuration (important toggles)
- Region: eu-west-2
- NAT: enabled (envs/foundation/terraform.tfvars -> enable_nat_gateway = true)
- ALB health check path: /healthz (envs/dev/terraform.tfvars -> tg_healthcheck_path)
- HTTPS: enabled (envs/dev/terraform.tfvars -> enable_https = true)
- ALB alias enabled in persistent: true (envs/persistent/terraform.tfvars -> enable_alb_alias = true)
- RDS managed master password: true (envs/data/terraform.tfvars -> manage_master_user_password = true)

## App runtime details
- FastAPI app with psycopg2 connection pool (SimpleConnectionPool).
- Readiness/liveness endpoints:
  - /healthz (liveness)
  - /readyz (DB readiness check)
  - /health.html (human-friendly DB check)
- Runs under non-root user (appuser) and a Python venv at /opt/app/venv.
- Uvicorn runs with --proxy-headers.

## VPC endpoints (envs/foundation/endpoints.tf)
- SSM, ssmmessages, ec2messages (interface)
- S3 gateway
- Secrets Manager (interface)

## ALB access logs bucket
- Now owned by envs/persistent (envs/persistent/logging.tf).
- envs/dev reads bucket name and prefix via remote state.
- `destroy_envs.sh` detaches the log bucket resources from state before destroying envs/persistent so logs are preserved. To manage it again after a rebuild, re-import the bucket resources into envs/persistent.
### Reattach ALB log bucket to Terraform (optional)
If you previously ran `destroy_envs.sh`, the ALB log bucket resources were detached from state to preserve logs. To manage the bucket again after a rebuild, re-import them:
```
cd envs/persistent

BUCKET_NAME="$(terraform output -raw alb_logs_bucket_name 2>/dev/null || true)"
if [[ -z "$BUCKET_NAME" ]]; then
  ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text 2>/dev/null || true)"
  if [[ -n "$ACCOUNT_ID" && "$ACCOUNT_ID" != "None" ]]; then
    BUCKET_NAME="analytics-dev-alb-logs-${ACCOUNT_ID}"
  else
    BUCKET_NAME="analytics-dev-alb-logs-<account_id>"
  fi
fi

terraform import aws_s3_bucket.alb_logs "$BUCKET_NAME"
terraform import aws_s3_bucket_public_access_block.alb_logs "$BUCKET_NAME"
terraform import aws_s3_bucket_server_side_encryption_configuration.alb_logs "$BUCKET_NAME"
terraform import aws_s3_bucket_ownership_controls.alb_logs "$BUCKET_NAME"
terraform import aws_s3_bucket_policy.alb_logs "$BUCKET_NAME"
```

## DB secrets update (latest change)
- RDS now manages the master password (manage_master_user_password = true).
- No plaintext DB password in tfvars.
- Data stack exports db_secret_arn from the RDS instance.
- Dev stack consumes db_secret_arn from the data stack and uses it in app user_data.

Note: envs/persistent still creates its own legacy DB secret; it is no longer used by the app. Optional cleanup later.

## Terraform remote state backend
- S3 bucket: analytics-tfstate-464975959576-eu-west-2
- DynamoDB table: analytics-terraform-locks
- Bootstrap stack: envs/bootstrap
- Backends configured for foundation, persistent, data, dev.
 - Bootstrap resources are protected with `prevent_destroy`.

## Remote state migration checklist
1) Bootstrap backend resources:
   - cd envs/bootstrap
   - terraform init
   - terraform apply
2) Migrate state in order:
   - cd envs/foundation && terraform init -migrate-state
   - cd envs/persistent && terraform init -migrate-state
   - cd envs/data && terraform init -migrate-state
   - cd envs/dev && terraform init -migrate-state
3) Verify each stack reads remote_state via S3 (envs/dev/remote_states.tf and envs/data/remotes_states.tf).
4) If migrating the ALB logs bucket from dev to persistent, move state entries:
   - terraform state mv -state=envs/dev/terraform.tfstate -state-out=envs/persistent/terraform.tfstate aws_s3_bucket.alb_logs aws_s3_bucket.alb_logs
   - terraform state mv -state=envs/dev/terraform.tfstate -state-out=envs/persistent/terraform.tfstate aws_s3_bucket_policy.alb_logs aws_s3_bucket_policy.alb_logs
   - terraform state mv -state=envs/dev/terraform.tfstate -state-out=envs/persistent/terraform.tfstate aws_s3_bucket_ownership_controls.alb_logs aws_s3_bucket_ownership_controls.alb_logs
   - terraform state mv -state=envs/dev/terraform.tfstate -state-out=envs/persistent/terraform.tfstate aws_s3_bucket_public_access_block.alb_logs aws_s3_bucket_public_access_block.alb_logs
   - terraform state mv -state=envs/dev/terraform.tfstate -state-out=envs/persistent/terraform.tfstate aws_s3_bucket_server_side_encryption_configuration.alb_logs aws_s3_bucket_server_side_encryption_configuration.alb_logs

## Provisioning order (when rebuilding)
1) envs/foundation
2) envs/persistent (set enable_alb_alias = false)
3) envs/data
4) envs/dev
5) Validate target health + HTTPS listener + /healthz
6) envs/persistent again (set enable_alb_alias = true) once the ALB exists

## Teardown order (when destroying)
1) envs/dev
2) envs/data
3) envs/persistent
4) envs/foundation

Bootstrap (`envs/bootstrap`) is intentionally skipped to preserve state.

Helper script: run `./destroy_envs.sh` from the repo root (supports extra `terraform destroy` args like `-auto-approve`, forces `enable_alb_alias=false`, and detaches the ALB log bucket resources for `envs/persistent`).

Helper rebuild script: run `./rebuild_envs.sh` from the repo root (runs `plan` before `apply` and validates target health + HTTPS). Plan output is saved to `envs/*/.rebuild.plan.txt`.

Both `destroy_envs.sh` and `rebuild_envs.sh` accept an optional leading `yes` to auto-approve.
Examples:
```
./destroy_envs.sh yes
./rebuild_envs.sh yes
./rebuild_envs.sh yes --plan-arg -no-color
./rebuild_envs.sh yes --init-arg -upgrade --apply-arg -lock=false
```
`verify_envs.sh` also accepts a leading `yes` (no apply; consistency only). It forces `enable_alb_alias=false` for the persistent plan so it can run when dev is down. Example:
```
./verify_envs.sh yes --plan-arg -no-color
./verify_envs.sh yes --init-arg -upgrade --plan-arg -lock=false
```

## Quick sanity checks
- Health:
  - https://analytics-dev.mixidility.com/healthz
  - https://analytics-dev.mixidility.com/readyz
- Target health:
  - aws elbv2 describe-target-health --target-group-arn <tg_arn> --region eu-west-2

## Notes and caveats
- NAT is required for user_data pip installs unless using pre-baked AMIs or internal package repos.
- When dev is down, `destroy_envs.sh` already passes `-var=enable_alb_alias=false` for `envs/persistent` to avoid ALB data source errors.
