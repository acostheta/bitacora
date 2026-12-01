#!/usr/bin/env python3
"""Configura SMTP y los correos de autenticación de Bitácora en Supabase.

Supabase bloquea la edición de plantillas en proyectos Free creados después del
2026-06-01 si usan su proveedor de correo por defecto. Para enviar códigos de 6
dígitos hace falta un SMTP propio.

Variables necesarias en .env:
  SUPABASE_URL
  SUPABASE_ACCESS_TOKEN
  SMTP_HOST
  SMTP_PORT
  SMTP_USER
  SMTP_PASS
  SMTP_SENDER_EMAIL
  SMTP_SENDER_NAME

Uso:
  python scripts/configure_auth.py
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

CONFIRMATION_SUBJECT = "Confirmá tu cuenta de Bitácora"
CONFIRMATION_CONTENT = """<h2>Confirmá tu cuenta de Bitácora</h2>
<p>¡Hola! Recibimos tu registro en Bitácora.</p>
<p>Tu código de confirmación es:</p>
<p style="font-size: 28px; font-weight: bold; letter-spacing: 6px;">{{ .Token }}</p>
<p>Escribilo en la app para activar tu cuenta. El código vence en 15 minutos.</p>
<p>También podés confirmar tu correo desde este enlace:</p>
<p><a href="{{ .ConfirmationURL }}">Confirmar correo</a></p>
<p>Si no creaste esta cuenta, podés ignorar este mensaje.</p>
"""

RECOVERY_SUBJECT = "Tu código para recuperar la contraseña"
RECOVERY_CONTENT = """<h2>Recuperar contraseña</h2>
<p>Recibimos una solicitud para cambiar la contraseña de tu cuenta de Bitácora.</p>
<p>Tu código de recuperación es:</p>
<p style="font-size: 28px; font-weight: bold; letter-spacing: 6px;">{{ .Token }}</p>
<p>Escribilo en la app junto con tu nueva contraseña. El código vence en 15 minutos.</p>
<p>También podés usar este enlace:</p>
<p><a href="{{ .ConfirmationURL }}">Restablecer contraseña</a></p>
<p>Si no solicitaste este cambio, podés ignorar este mensaje.</p>
"""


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


def main() -> None:
    env = load_env()
    base = env.get("SUPABASE_URL", "").rstrip("/")
    token = env.get("SUPABASE_ACCESS_TOKEN", "")
    smtp_host = env.get("SMTP_HOST", "").strip()
    smtp_port = env.get("SMTP_PORT", "").strip() or "587"
    smtp_user = env.get("SMTP_USER", "").strip()
    smtp_pass = env.get("SMTP_PASS", "").strip()
    sender_email = env.get("SMTP_SENDER_EMAIL", "").strip()
    sender_name = env.get("SMTP_SENDER_NAME", "Bitácora").strip()

    missing = [
        name
        for name, value in [
            ("SUPABASE_URL", base),
            ("SUPABASE_ACCESS_TOKEN", token),
            ("SMTP_HOST", smtp_host),
            ("SMTP_PORT", smtp_port),
            ("SMTP_USER", smtp_user),
            ("SMTP_PASS", smtp_pass),
            ("SMTP_SENDER_EMAIL", sender_email),
        ]
        if not value
    ]
    if missing:
        print(
            "Faltan variables en .env: " + ", ".join(missing),
            file=sys.stderr,
        )
        print(
            "Configurá un SMTP propio (Brevo, Resend, Gmail con contraseña de "
            "aplicación, etc.) antes de ejecutar este script.",
            file=sys.stderr,
        )
        sys.exit(1)

    ref = urllib.parse.urlparse(base).hostname.split(".")[0]
    endpoint = f"https://api.supabase.com/v1/projects/{ref}/config/auth"
    headers = {
        "Authorization": f"Bearer {token}",
        "Content-Type": "application/json",
    }

    payload = {
        "disable_signup": False,
        "mailer_autoconfirm": False,
        "mailer_otp_length": 6,
        "mailer_otp_exp": 900,
        "mailer_subjects_confirmation": CONFIRMATION_SUBJECT,
        "mailer_templates_confirmation_content": CONFIRMATION_CONTENT,
        "mailer_subjects_recovery": RECOVERY_SUBJECT,
        "mailer_templates_recovery_content": RECOVERY_CONTENT,
        "smtp_host": smtp_host,
        "smtp_port": smtp_port,
        "smtp_user": smtp_user,
        "smtp_pass": smtp_pass,
        "smtp_admin_email": sender_email,
        "smtp_sender_name": sender_name,
        "smtp_max_frequency": 30,
        "rate_limit_email_sent": 30,
    }

    request = urllib.request.Request(
        endpoint,
        data=json.dumps(payload).encode("utf-8"),
        headers=headers,
        method="PATCH",
    )
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            print(f"Configuración aplicada: HTTP {response.status}")
    except urllib.error.HTTPError as error:
        print(f"ERROR: HTTP {error.code} {error.read().decode()}", file=sys.stderr)
        sys.exit(1)

    verify = urllib.request.Request(endpoint, headers=headers)
    with urllib.request.urlopen(verify, timeout=60) as response:
        data = json.loads(response.read().decode("utf-8"))

    print("smtp_host:", data.get("smtp_host"))
    print("smtp_port:", data.get("smtp_port"))
    print("smtp_admin_email:", data.get("smtp_admin_email"))
    print("mailer_otp_length:", data.get("mailer_otp_length"))
    print("mailer_otp_exp:", data.get("mailer_otp_exp"))
    print("mailer_subjects_confirmation:", data.get("mailer_subjects_confirmation"))
    print("mailer_subjects_recovery:", data.get("mailer_subjects_recovery"))
    print(
        "tiene Token en confirmación:",
        "{{ .Token }}" in (data.get("mailer_templates_confirmation_content") or ""),
    )
    print(
        "tiene Token en recuperación:",
        "{{ .Token }}" in (data.get("mailer_templates_recovery_content") or ""),
    )


if __name__ == "__main__":
    main()
