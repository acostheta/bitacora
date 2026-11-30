---
description: Feature de administración de usuarios, subgrupos y catálogo.
mode: subagent
permissions:
  - action: edit
    resource: "*"
    effect: deny
  - action: edit
    resource: "lib/features/usuarios_admin/**"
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

Implementa la feature `usuarios_admin`.

Incluye:

- Listado y edición de usuarios.
- Asignación de rol, rama y subgrupo.
- Activación/desactivación.
- CRUD de patrullas y equipos.
- CRUD de etapas y pruebas.
- Solo accesible para admin y adulto según las reglas.

Reglas:

- Admin puede todo.
- Adulto solo su rama.
- No implementes feed.
- No permitas que un joven se asigne rol o rama.
- No toques auth, adelanto ni evidencias.
- La UI de esta feature queda diferida si el sprint actual no la incluye.
