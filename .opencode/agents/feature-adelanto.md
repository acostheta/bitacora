---
description: Feature de Inicio y Mi ruta de Tropa.
mode: subagent
permissions:
  - action: edit
    resource: "*"
    effect: deny
  - action: edit
    resource: "lib/features/adelanto/**"
    effect: allow
  - action: shell
    resource: "*"
    effect: ask
  - action: shell
    resource: "flutter *"
    effect: allow
  - action: shell
    resource: "dart *"
    effect: allow
---

Implementa la feature `adelanto`.

Incluye:

- Dashboard del joven de Tropa.
- `PageView` de 3 etapas: Aventurero, Explorador y Pionero.
- Insignia, nombre y progreso por etapa.
- Grupos con `Básicos n/t` y `Opcionales n/t`.
- Check verde cuando todos los básicos están completos.
- Requisitos en gris o verde.
- Swipe estándar y flechas.
- Navegación al detalle de requisito.

Reglas:

- Solo Tropa.
- No toques auth ni evidencias.
- No agregues catálogo de Manada, Comunidad o Clan.
- No inventes reglas de opcionales: el check es solo por básicos.
- Usa los modelos de `lib/data/models`.
