#!/usr/bin/env python3
"""Genera el seed de indicadores de logro desde indicadores.md.

Distribuye los indicadores de cada área de forma rotativa entre las etapas de
la unidad para que todas las etapas reciban una carga equilibrada y una mezcla
de áreas.

Uso:
  python scripts/generate_logros_seed.py
"""

from __future__ import annotations

import argparse
import json
import re
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ENV_FILE = ROOT / ".env"
INDICADORES = ROOT / "indicadores.md"
DEFAULT_OUT = "supabase/migrations/0017_seed_indicadores_logro.sql"

AREA_ORDER = {
    "Corporalidad": 1,
    "Creatividad": 2,
    "Carácter": 3,
    "Afectividad": 4,
    "Sociabilidad": 5,
    "Espiritualidad": 6,
}
STAGE_MAP = [
    ("Manada", "manada"),
    ("Tropa", "tropa"),
    ("Comunidad", "comunidad"),
    ("Clan", "clan"),
]


def load_env() -> dict[str, str]:
    env: dict[str, str] = {}
    if not ENV_FILE.exists():
        return env
    for raw in ENV_FILE.read_text(encoding="utf-8-sig").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        env[key.strip()] = value.strip().strip('"').strip("'")
    return env


def fetch_etapas(base: str, key: str, rama: str) -> list[dict]:
    query = urllib.parse.urlencode(
        {"select": "orden,nombre", "rama": f"eq.{rama}", "order": "orden"}
    )
    request = urllib.request.Request(
        f"{base.rstrip('/')}/rest/v1/etapas?{query}",
        headers={
            "apikey": key,
            "Authorization": f"Bearer {key}",
            "Content-Type": "application/json",
        },
    )
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            return json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as error:
        print(f"ERROR consultando etapas de {rama}: {error}", file=sys.stderr)
        sys.exit(1)


def parse_markdown() -> dict[str, dict[str, list[str]]]:
    text = INDICADORES.read_text(encoding="utf-8")
    table = text.split("## Tabla de indicadores", 1)[1]
    data: dict[str, dict[str, list[str]]] = {}

    for line in table.splitlines():
        if not line.startswith("|"):
            continue
        cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
        if len(cells) != 3 or cells[0] in ("Área de desarrollo", "---"):
            continue
        area, stage_text, indicator_cell = cells
        if area not in AREA_ORDER:
            continue

        rama = None
        for needle, value in STAGE_MAP:
            if needle in stage_text:
                rama = value
                break
        if rama is None:
            continue

        items = []
        for part in indicator_cell.split("<br>"):
            item = part.strip()
            if item.startswith("•"):
                item = item[1:].strip()
            if item and item != "—":
                items.append(item)
        if not items:
            continue

        data.setdefault(rama, {}).setdefault(area, []).extend(items)

    return data


def sql_quote(value: str) -> str:
    return "'" + value.replace("'", "''") + "'"


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--ramas",
        default="manada,tropa,clan",
        help="Ramas separadas por coma: manada,tropa,comunidad,clan",
    )
    parser.add_argument(
        "--out",
        default=DEFAULT_OUT,
        help="Ruta del archivo SQL de salida",
    )
    args = parser.parse_args()
    selected = {value.strip() for value in args.ramas.split(",") if value.strip()}
    out = ROOT / args.out

    env = load_env()
    base = env.get("SUPABASE_URL", "")
    key = env.get("SUPABASE_SERVICE_ROLE_KEY", "")
    if not base or not key:
        print("Falta SUPABASE_URL o SUPABASE_SERVICE_ROLE_KEY en .env", file=sys.stderr)
        sys.exit(1)

    data = {
        rama: areas
        for rama, areas in parse_markdown().items()
        if rama in selected
    }
    if not data:
        print("No hay datos para las ramas seleccionadas", file=sys.stderr)
        sys.exit(1)

    rows: list[tuple[str, int, str, int, int, str]] = []
    summary: dict[str, list[int]] = {}

    for rama, areas in data.items():
        etapas = fetch_etapas(base, key, rama)
        n = len(etapas)
        if n == 0:
            print(f"No hay etapas para {rama}", file=sys.stderr)
            sys.exit(1)

        assigned: dict[int, list[tuple[int, int, str, str]]] = {
            index: [] for index in range(n)
        }
        for area_index, (area, items) in enumerate(areas.items()):
            area_order = AREA_ORDER[area]
            for item_index, item in enumerate(items):
                stage_index = (area_index + item_index) % n
                assigned[stage_index].append(
                    (area_order, item_index, area, item)
                )

        counts = []
        for stage_index in range(n):
            selected = sorted(assigned[stage_index], key=lambda row: (row[0], row[1]))
            counts.append(len(selected))
            for orden, (area_order, _, area, item) in enumerate(selected, start=1):
                rows.append(
                    (
                        rama,
                        etapas[stage_index]["orden"],
                        area,
                        area_order,
                        orden,
                        item,
                    )
                )
        summary[rama] = counts

    lines = [
        "-- Bitácora — Seed de indicadores de logro",
        "-- Generado por scripts/generate_logros_seed.py desde indicadores.md.",
        "-- Los indicadores de cada área se reparten de forma rotativa entre las",
        "-- etapas de la unidad para equilibrar la cantidad de objetivos.",
        "",
        "begin;",
        "",
    ]
    for rama, counts in summary.items():
        lines.append(f"-- {rama}: {counts} (total {sum(counts)})")
    lines.extend(
        [
            "",
            "insert into public.indicadores_logro (",
            "  etapa_id, rama, area, area_orden, orden, descripcion",
            ")",
            "select",
            "  e.id,",
            "  v.rama::public.rama_scout,",
            "  v.area,",
            "  v.area_orden,",
            "  v.orden,",
            "  v.descripcion",
            "from (values",
        ]
    )

    value_lines = []
    for rama, etapa_orden, area, area_orden, orden, descripcion in rows:
        value_lines.append(
            "  ("
            + ", ".join(
                [
                    sql_quote(rama),
                    str(etapa_orden),
                    sql_quote(area),
                    str(area_orden),
                    str(orden),
                    sql_quote(descripcion),
                ]
            )
            + ")"
        )
    lines.append(",\n".join(value_lines))
    lines.extend(
        [
            ") as v(rama, etapa_orden, area, area_orden, orden, descripcion)",
            "join public.etapas e",
            "  on e.rama = v.rama::public.rama_scout",
            " and e.orden = v.etapa_orden",
            "on conflict (etapa_id, orden) do update set",
            "  rama = excluded.rama,",
            "  area = excluded.area,",
            "  area_orden = excluded.area_orden,",
            "  descripcion = excluded.descripcion;",
            "",
            "commit;",
            "",
        ]
    )

    out.write_text("\n".join(lines), encoding="utf-8")
    print("written", out, out.stat().st_size)
    for rama, counts in summary.items():
        print(rama, counts, sum(counts))


if __name__ == "__main__":
    main()
