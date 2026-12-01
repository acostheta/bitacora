#!/usr/bin/env python3
"""Aplica el esquema y el seed de Bitácora usando la Management API de Supabase.

Requiere SUPABASE_URL y SUPABASE_ACCESS_TOKEN en .env.
No necesita contraseña de base ni conexión directa a PostgreSQL.
"""

from __future__ import annotations

import json
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ENV_FILE = ROOT / ".env"
MIGRATIONS = ROOT / "supabase" / "migrations"


def load_env() -> dict[str, str]:
    env: dict[str, str] = {}
    if ENV_FILE.exists():
        for raw in ENV_FILE.read_text(encoding="utf-8-sig").splitlines():
            line = raw.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, value = line.split("=", 1)
            env[key.strip()] = value.strip().strip('"').strip("'")
    return env


ENV = load_env()
BASE = ENV.get("SUPABASE_URL", "").rstrip("/")
TOKEN = ENV.get("SUPABASE_ACCESS_TOKEN", "")

if not BASE or not TOKEN:
    print("Falta SUPABASE_URL o SUPABASE_ACCESS_TOKEN en .env", file=sys.stderr)
    sys.exit(1)

REF = urllib.parse.urlparse(BASE).hostname.split(".")[0]  # type: ignore[union-attr]
ENDPOINT = f"https://api.supabase.com/v1/projects/{REF}/database/query"


def query(sql: str):
    request = urllib.request.Request(
        ENDPOINT,
        data=json.dumps({"query": sql}).encode("utf-8"),
        headers={
            "Authorization": f"Bearer {TOKEN}",
            "Content-Type": "application/json",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=180) as response:
            raw = response.read().decode("utf-8")
            return response.status, json.loads(raw) if raw else None
    except urllib.error.HTTPError as error:
        raw = error.read().decode("utf-8")
        try:
            payload = json.loads(raw)
        except json.JSONDecodeError:
            payload = raw
        return error.code, payload


def must_query(sql: str, label: str):
    status, payload = query(sql)
    if status not in (200, 201):
        print(f"ERROR en {label}: HTTP {status} {payload}", file=sys.stderr)
        sys.exit(1)
    return payload


def main() -> None:
    status, payload = query("select to_regclass('public.profiles') as profiles;")
    if status not in (200, 201):
        print(f"ERROR verificando esquema: HTTP {status} {payload}", file=sys.stderr)
        sys.exit(1)

    exists = bool(payload and payload[0].get("profiles"))

    if not exists:
        schema = (MIGRATIONS / "0001_initial_schema.sql").read_text(encoding="utf-8")
        must_query(schema, "0001_initial_schema.sql")
        print("Esquema aplicado.")
    else:
        print("El esquema ya existe; se omite 0001_initial_schema.sql.")

    # Las migraciones posteriores a 0001 son idempotentes y se aplican
    # en orden. 0001 solo se ejecuta si el esquema todavía no existe.
    for migration in sorted(MIGRATIONS.glob("*.sql")):
        if migration.name == "0001_initial_schema.sql":
            continue
        must_query(migration.read_text(encoding="utf-8"), migration.name)
        print(f"{migration.name} aplicado.")

    counts = must_query(
        """
        select
          (select count(*) from public.etapas) as etapas,
          (select count(*) from public.pruebas) as pruebas,
          (select count(*) from public.subgrupos) as subgrupos;
        """,
        "conteos",
    )
    print("Conteos:", counts)


if __name__ == "__main__":
    main()
