# Stack Implementation Overview

This repository is organized into layered Terraform stacks under `envs/` to stand up a small analytics app in AWS (VPC, ALB, FastAPI app, Postgres, TLS, logging, and alarms). Each layer keeps concerns separated and shares outputs through `terraform_remote_state`.

## Stack layout
- `foundation/`: VPC (DNS enabled), public + private-app + private-data subnets across AZs, single NAT Gateway (dev-optimized), route tables, ALB/App/DB security groups, and VPC endpoints (SSM/SSMmessages/EC2messages/Secrets Manager + S3 gateway). SG rules cover HTTP/HTTPS ingress on the ALB, ALB→App on `app_port`, App→DB PostgreSQL, and HTTPS egress.
- `data/`: PostgreSQL RDS instance (Postgres 16, gp3, small dev sizing, Multi-AZ off, 1-day backup) in private-data subnets and DB SG. Outputs the DB endpoint.
- `persistent/`: Secrets Manager secret for DB credentials (name `<name>/<db_secret_suffix>`, recovery window default 30d), ACM certificate + DNS validation for the ALB hostname, and Route 53 alias pointing to the ALB (when enabled).
- `dev/`: App stack that consumes the above:
  - ALB + target group + listeners (HTTP or HTTP→HTTPS redirect + HTTPS with ACM cert), Auto Scaling Group with Launch Template using Amazon Linux 2023 and the FastAPI user-data.
  - FastAPI app (via `modules/app/user_data_app.tpl`): installs FastAPI/Uvicorn/psycopg2/boto3, reads DB creds from Secrets Manager, ensures `events` table exists, serves `/`, `/health.html`, `/events` (list), `/events` POST (insert), `/robots.txt`.
  - SSM test client instance in a private app subnet (no SSH, SSM-only) with IMDSv2 enforced.
  - ALB access logs to S3 with SSE, public access blocked, bucket-owner preferred, and correct ELB log-delivery principals.
  - CloudWatch alarms: target group unhealthy host count > 0, ALB 5XX > 0 (5m), target group 5XX > 0 (5m), optional ALB p95 latency threshold. Optional SNS topic + email subscriptions for alarm notifications.

## HTTPS and DNS
- ACM certificate and Route 53 validation live in `persistent/`. When `enable_https` is true and a domain/zone are provided, an alias record points the friendly hostname to the ALB.
- The ALB module in `dev/` consumes the certificate ARN from `persistent/` and configures HTTPS and HTTP→HTTPS redirect when enabled.

## Logging and monitoring
- ALB access logging is enabled when `enable_alb_access_logs` is true. Logs land in the dedicated S3 bucket with the configured prefix.
- CloudWatch alarms can notify via SNS when `enable_alarm_notifications` is true and email subscriptions are supplied.

## Remote state wiring
- `dev/` reads network/SG outputs from `foundation/`, the DB endpoint from `data/`, and the DB secret + ACM cert from `persistent/`.
- `data/` also consumes network outputs from `foundation/`.

## Key outputs (dev stack)
- ALB DNS name and Route 53 alias (when HTTPS/DNS enabled).
- ALB log bucket name.
- App Auto Scaling Group and target group ARNs.
- RDS endpoint (from the data stack) and the DB secret ARN (from persistent).
- SSM test client instance ID for Session Manager access.

## Operational notes
- The FastAPI service is managed by `systemd` (`analytics-api.service`) and runs Uvicorn on the configured `APP_PORT`.
- Dev defaults favor cost and simplicity (single NAT, small RDS, short backup retention, no deletion protection). Increase durability and capacity for production.

## Destroy and rebuild order
- Bootstrap backend (`envs/bootstrap`) must stay up. It stores remote state in S3 and uses DynamoDB for locking.
- `destroy_envs.sh` tears down in this order: `envs/dev` → `envs/data` → `envs/persistent` → `envs/foundation`, passes `-var=enable_alb_alias=false`, and detaches ALB log bucket resources from state for `envs/persistent` to preserve logs.
- Rebuild order:
  - `envs/foundation`
  - `envs/persistent` (set `enable_alb_alias = false`)
  - `envs/data`
  - `envs/dev`
  - Validate target health, HTTPS listener, and `/healthz`.
  - `envs/persistent` again (set `enable_alb_alias = true` once the ALB exists).

Both `destroy_envs.sh` and `rebuild_envs.sh` accept an optional leading `yes` to auto-approve.
Examples:
```
./destroy_envs.sh yes
./rebuild_envs.sh yes
./rebuild_envs.sh yes --plan-arg -no-color
./rebuild_envs.sh yes --init-arg -upgrade --apply-arg -lock=false
```
`verify_envs.sh` also accepts a leading `yes` (no apply; consistency only). It forces `enable_alb_alias=false` for the persistent plan to avoid ALB data source errors. Example:
```
./verify_envs.sh yes --plan-arg -no-color
./verify_envs.sh yes --init-arg -upgrade --plan-arg -lock=false
```
