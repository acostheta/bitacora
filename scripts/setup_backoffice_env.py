#!/usr/bin/env python3
"""Genera backoffice/.env.local a partir del .env de la raíz.

Uso:
  python scripts/setup_backoffice_env.py

No imprime ni commitea secretos. .env.local está ignorado por Git.
"""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ENV_FILE = ROOT / ".env"
TARGET = ROOT / "backoffice" / ".env.local"

REQUIRED = {
    "SUPABASE_URL": "NEXT_PUBLIC_SUPABASE_URL",
    "SUPABASE_ANON_KEY": "NEXT_PUBLIC_SUPABASE_ANON_KEY",
    "SUPABASE_SERVICE_ROLE_KEY": "SUPABASE_SERVICE_ROLE_KEY",
}


def load_env() -> dict[str, str]:
    env: dict[str, str] = {}
    if not ENV_FILE.exists():
        print("No existe .env en la raíz del proyecto.", file=sys.stderr)
        sys.exit(1)

    for raw in ENV_FILE.read_text(encoding="utf-8-sig").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        env[key.strip()] = value.strip().strip('"').strip("'")

    return env


def main() -> None:
    env = load_env()
    missing = [key for key in REQUIRED if not env.get(key)]
    if missing:
        print(
            "Faltan variables en .env: " + ", ".join(missing),
            file=sys.stderr,
        )
        sys.exit(1)

    lines = [
        "# Generado por scripts/setup_backoffice_env.py",
        "# No commitear: contiene la service_role key.",
        "",
    ]
    for source, target in REQUIRED.items():
        lines.append(f"{target}={env[source]}")

    TARGET.parent.mkdir(parents=True, exist_ok=True)
    TARGET.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"Generado {TARGET.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
