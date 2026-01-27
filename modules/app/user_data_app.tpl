#!/bin/bash
set -euo pipefail

APP_PORT="${app_port}"
DB_SECRET_ID="${db_secret_id}"
AWS_REGION="${aws_region}"
DB_HOST="${db_host}"
DB_PORT="${db_port}"
DB_NAME="${db_name}"

# Ensure required packages are present
if ! command -v python3 >/dev/null 2>&1; then
  dnf -y install python3
fi
# Ensure SSM agent is installed and running (required for Session Manager)
if ! systemctl is-active --quiet amazon-ssm-agent; then
  dnf -y install amazon-ssm-agent
  systemctl enable --now amazon-ssm-agent
fi
# Install pip (skip system update to avoid curl conflicts on AL2023)
dnf -y install --allowerasing python3-pip

id -u appuser >/dev/null 2>&1 || useradd --system --no-create-home --shell /sbin/nologin appuser

mkdir -p /opt/app
chmod 755 /opt/app
chown -R appuser:appuser /opt/app

# Use a virtualenv to keep app deps isolated from the system Python
sudo -u appuser /usr/bin/python3 -m venv /opt/app/venv
sudo -u appuser /opt/app/venv/bin/pip install --no-cache-dir fastapi "uvicorn[standard]" psycopg2-binary boto3

cat >/opt/app/app.py <<'PY'
import json
import os
import logging
from typing import Optional

import boto3
from psycopg2.extras import RealDictCursor
from psycopg2.pool import SimpleConnectionPool
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field
from fastapi.responses import HTMLResponse, PlainTextResponse

APP_PORT = int(os.environ.get("APP_PORT", "8080"))
DB_SECRET_ID = os.environ["DB_SECRET_ID"]
AWS_REGION = os.environ.get("AWS_REGION", "eu-west-2")

app = FastAPI(title="Analytics API", version="0.1.0")

_secret_cache = None
_pool: Optional[SimpleConnectionPool] = None
_db_ready = False
log = logging.getLogger("analytics-api")
logging.basicConfig(level=logging.INFO)


class EventIn(BaseModel):
    event_type: str = Field(min_length=1, max_length=64)
    source: Optional[str] = Field(default=None, max_length=64)
    note: Optional[str] = Field(default=None, max_length=256)


def get_secret():
    global _secret_cache
    if _secret_cache is not None:
        return _secret_cache

    sm = boto3.client("secretsmanager", region_name=AWS_REGION)
    resp = sm.get_secret_value(SecretId=DB_SECRET_ID)
    secret = json.loads(resp["SecretString"])
    # Fill in missing fields from env (RDS-managed secrets may omit host/dbname)
    if not secret.get("host"):
        env_host = os.environ.get("DB_HOST")
        if env_host:
            secret["host"] = env_host
    if not secret.get("port"):
        env_port = os.environ.get("DB_PORT")
        if env_port:
            secret["port"] = env_port
    if not secret.get("dbname"):
        env_dbname = os.environ.get("DB_NAME")
        if env_dbname:
            secret["dbname"] = env_dbname
    # Expected keys: username, password, dbname, host, port
    _secret_cache = secret
    return secret


def get_pool() -> SimpleConnectionPool:
    global _pool
    if _pool is not None:
        return _pool

    s = get_secret()
    _pool = SimpleConnectionPool(
        minconn=1,
        maxconn=5,
        host=s["host"],
        port=int(s.get("port", 5432)),
        dbname=s["dbname"],
        user=s["username"],
        password=s["password"],
        connect_timeout=5,
    )
    return _pool


def with_conn(fn):
    pool = get_pool()
    conn = pool.getconn()
    try:
        return fn(conn)
    finally:
        pool.putconn(conn)


def init_schema():
    sql = """
    create table if not exists events (
      id bigserial primary key,
      created_at timestamptz not null default now(),
      event_type text not null,
      source text,
      note text
    );
    """
    def _do(conn):
        with conn.cursor() as cur:
            cur.execute(sql)
        conn.commit()

    with_conn(_do)


@app.on_event("startup")
def startup():
    global _db_ready
    # Validate DB connectivity and ensure schema exists, but don't crash the service
    try:
        init_schema()
        _db_ready = True
    except Exception as exc:
        _db_ready = False
        log.error("DB init failed on startup: %s", exc)


@app.get("/", response_class=HTMLResponse)
def root():
    return "<h1>OK</h1><p>ALB → API path is working.</p>"


@app.get("/healthz")
def healthz():
    return {"ok": True}


@app.get("/readyz")
def readyz():
    global _db_ready
    try:
        def _do(conn):
            with conn.cursor() as cur:
                cur.execute("select 1;")

        with_conn(_do)
        _db_ready = True
        return {"ok": True}
    except Exception as exc:
        _db_ready = False
        raise HTTPException(status_code=503, detail=f"DB not ready: {exc}")


@app.get("/health.html", response_class=HTMLResponse)
def health():
    try:
        def _do(conn):
            with conn.cursor() as cur:
                cur.execute("select now();")
                return cur.fetchone()

        now_row = with_conn(_do)
        return f"""
        <h1>OK</h1>
        <p>DB connectivity verified via Secrets Manager.</p>
        <pre>{now_row[0]}</pre>
        """
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"DB check failed: {e}")


@app.post("/events")
def create_event(evt: EventIn):
    try:
        def _do(conn):
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute(
                    "insert into events(event_type, source, note) values (%s, %s, %s) returning id, created_at, event_type, source, note",
                    (evt.event_type, evt.source, evt.note),
                )
                row = cur.fetchone()
            conn.commit()
            return row

        row = with_conn(_do)
        return {"ok": True, "event": row}
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Insert failed: {e}")


@app.get("/events")
def list_events(limit: int = 20):
    limit = max(1, min(limit, 200))
    try:
        def _do(conn):
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute(
                    "select id, created_at, event_type, source, note from events order by id desc limit %s",
                    (limit,),
                )
                return cur.fetchall()

        rows = with_conn(_do)
        return {"ok": True, "count": len(rows), "items": rows}
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Query failed: {e}")


@app.get("/robots.txt", response_class=PlainTextResponse)
def robots():
    return "User-agent: *\nDisallow: /\n"
PY

chown -R appuser:appuser /opt/app

cat >/etc/systemd/system/analytics-api.service <<EOF
[Unit]
Description=Analytics API (FastAPI/Uvicorn)
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
Environment=APP_PORT=$APP_PORT
Environment=DB_SECRET_ID=$DB_SECRET_ID
Environment=AWS_REGION=$AWS_REGION
Environment=DB_HOST=$DB_HOST
Environment=DB_PORT=$DB_PORT
Environment=DB_NAME=$DB_NAME
WorkingDirectory=/opt/app
ExecStart=/opt/app/venv/bin/python -m uvicorn app:app --host 0.0.0.0 --port $APP_PORT --proxy-headers
Restart=always
RestartSec=2
User=appuser
Group=appuser

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now analytics-api.service

# Quick local smoke test (won’t fail the whole boot if it’s not up instantly)
sleep 2
curl -fsS "http://127.0.0.1:$APP_PORT/" >/dev/null || true
