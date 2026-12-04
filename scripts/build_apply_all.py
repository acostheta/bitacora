#!/usr/bin/env python3
"""Regenera supabase/apply_all.sql a partir de las migraciones."""

from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MIGRATIONS = ROOT / "supabase" / "migrations"
TARGET = ROOT / "supabase" / "apply_all.sql"


def main() -> None:
    files = sorted(MIGRATIONS.glob("*.sql"))
    if not files:
        raise SystemExit("No hay migraciones.")

    first = files[0].name.split("_")[0]
    last = files[-1].name.split("_")[0]

    parts = [
        "-- Bitácora — Aplicar todo el esquema y los seeds",
        "-- Pegar completo en Supabase Dashboard > SQL Editor > Run.",
        f"-- Generado desde {first} a {last}.",
        "",
    ]

    for file in files:
        parts.append(f"-- ===== {file.name} =====")
        parts.append(file.read_text(encoding="utf-8-sig").rstrip())
        parts.append("")

    TARGET.write_text("\n".join(parts).rstrip() + "\n", encoding="utf-8")
    print(f"Generado {TARGET.relative_to(ROOT)} ({len(files)} migraciones)")


if __name__ == "__main__":
    main()
