#!/usr/bin/env python3
"""Crea los usuarios demo de Bitácora usando la Admin API de Supabase.

Uso:
  1. Copiar .env.example a .env y completar SUPABASE_URL y
     SUPABASE_SERVICE_ROLE_KEY.
  2. python scripts/seed_demo_users.py

El service_role nunca debe usarse en Flutter ni commitearse.
"""

from __future__ import annotations

import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ENV_FILE = ROOT / ".env"


def load_env() -> dict[str, str]:
    env: dict[str, str] = {}
    if ENV_FILE.exists():
        for raw in ENV_FILE.read_text(encoding="utf-8").splitlines():
            line = raw.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, value = line.split("=", 1)
            env[key.strip()] = value.strip().strip('"').strip("'")
    for key in ("SUPABASE_URL", "SUPABASE_SERVICE_ROLE_KEY"):
        if key in os.environ:
            env.setdefault(key, os.environ[key])
    return env


ENV = load_env()
BASE = ENV.get("SUPABASE_URL", "").rstrip("/")
SERVICE_KEY = ENV.get("SUPABASE_SERVICE_ROLE_KEY", "")

if not BASE or not SERVICE_KEY:
    print("Falta SUPABASE_URL o SUPABASE_SERVICE_ROLE_KEY en .env", file=sys.stderr)
    sys.exit(1)

HEADERS = {
    "apikey": SERVICE_KEY,
    "Authorization": f"Bearer {SERVICE_KEY}",
    "Content-Type": "application/json",
}


def request(method: str, path: str, body: dict | None = None):
    url = f"{BASE}{path}"
    data = json.dumps(body).encode("utf-8") if body is not None else None
    req = urllib.request.Request(url, data=data, headers=HEADERS, method=method)
    try:
        with urllib.request.urlopen(req, timeout=30) as res:
            raw = res.read().decode("utf-8")
            return res.status, json.loads(raw) if raw else None
    except urllib.error.HTTPError as err:
        raw = err.read().decode("utf-8")
        try:
            payload = json.loads(raw)
        except json.JSONDecodeError:
            payload = raw
        return err.code, payload


def find_user_by_email(email: str) -> str | None:
    status, data = request("GET", "/rest/v1/profiles?select=id&email=eq." + urllib.parse.quote(email))
    if status == 200 and data:
        return data[0]["id"]

    status, data = request("GET", "/auth/v1/admin/users?page=1&per_page=1000")
    if status == 200 and data:
        for user in data.get("users", []):
            if (user.get("email") or "").lower() == email.lower():
                return user.get("id")
    return None


def create_or_update_user(email: str, password: str, nombres: str, apellidos: str) -> str:
    # Si ya existe, no intentamos crearlo de nuevo: la Admin API puede cerrar
    # la conexión ante un email duplicado. Actualizamos la contraseña y seguimos.
    existing = find_user_by_email(email)
    if existing:
        status, data = request(
            "PUT", f"/auth/v1/admin/users/{existing}", {"password": password}
        )
        if status not in (200, 204):
            print(
                f"Advertencia al actualizar contraseña de {email}: {status} {data}",
                file=sys.stderr,
            )
        return existing

    body = {
        "email": email,
        "password": password,
        "email_confirm": True,
        "user_metadata": {"nombres": nombres, "apellidos": apellidos},
    }
    try:
        status, data = request("POST", "/auth/v1/admin/users", body)
    except urllib.error.URLError:
        # Si la conexión se cortó después de crear el usuario, lo buscamos.
        time.sleep(1)
        existing = find_user_by_email(email)
        if existing:
            return existing
        raise

    if status in (200, 201) and isinstance(data, dict) and data.get("id"):
        return data["id"]

    user_id = find_user_by_email(email)
    if not user_id:
        print(f"No se pudo crear ni encontrar el usuario {email}: {status} {data}", file=sys.stderr)
        sys.exit(1)

    status, data = request("PUT", f"/auth/v1/admin/users/{user_id}", {"password": password})
    if status not in (200, 204):
        print(f"Advertencia al actualizar contraseña de {email}: {status} {data}", file=sys.stderr)
    return user_id


def subgrupo_id(nombre: str) -> str | None:
    status, data = request(
        "GET",
        "/rest/v1/subgrupos?select=id&nombre=eq." + urllib.parse.quote(nombre),
    )
    if status == 200 and data:
        return data[0]["id"]
    return None


def update_profile(user_id: str, profile: dict) -> None:
    # El trigger de auth crea el perfil; reintentamos por si hay latencia.
    for _ in range(5):
        status, data = request(
            "PATCH",
            f"/rest/v1/profiles?id=eq.{user_id}",
            profile,
        )
        if status in (200, 204):
            return
        time.sleep(0.5)
    print(f"No se pudo actualizar el perfil {user_id}: {status} {data}", file=sys.stderr)
    sys.exit(1)


def main() -> None:
    patrulla = subgrupo_id("Patrulla Águila")

    users = [
        {
            "email": "admin@bitacora.dev",
            "password": "Bitacora123!",
            "nombres": "Admin",
            "apellidos": "Bitácora",
            "profile": {"rol": "admin", "rama": None, "subgrupo_id": None, "activo": True},
        },
        {
            "email": "adulto@bitacora.dev",
            "password": "Bitacora123!",
            "nombres": "Adulto",
            "apellidos": "Tropa",
            "profile": {"rol": "adulto", "rama": "tropa", "subgrupo_id": None, "activo": True},
        },
        {
            "email": "joven.tropa@bitacora.dev",
            "password": "Bitacora123!",
            "nombres": "Joven",
            "apellidos": "Tropa",
            "profile": {"rol": "joven", "rama": "tropa", "subgrupo_id": patrulla, "activo": True},
        },
        {
            "email": "joven.manada@bitacora.dev",
            "password": "Bitacora123!",
            "nombres": "Joven",
            "apellidos": "Manada",
            "profile": {"rol": "joven", "rama": "manada", "subgrupo_id": None, "activo": True},
        },
        {
            "email": "joven.clan@bitacora.dev",
            "password": "Bitacora123!",
            "nombres": "Joven",
            "apellidos": "Clan",
            "profile": {"rol": "joven", "rama": "clan", "subgrupo_id": None, "activo": True},
        },
        {
            "email": "adulto.clan@bitacora.dev",
            "password": "Bitacora123!",
            "nombres": "Adulto",
            "apellidos": "Clan",
            "profile": {"rol": "adulto", "rama": "clan", "subgrupo_id": None, "activo": True},
        },
    ]

    for user in users:
        user_id = create_or_update_user(
            user["email"], user["password"], user["nombres"], user["apellidos"]
        )
        update_profile(user_id, user["profile"])
        print(f"OK {user['email']} ({user_id})")


if __name__ == "__main__":
    main()
