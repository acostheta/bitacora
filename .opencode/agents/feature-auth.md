---
description: Feature de autenticación y perfil de Bitácora.
mode: subagent
permissions:
  - action: edit
    resource: "*"
    effect: deny
  - action: edit
    resource: "lib/features/auth/**"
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

Implementa la feature `auth`.

Incluye:

- Login con email y contraseña.
- Sesión persistente.
- Provider de sesión y perfil.
- Guards de rol y rama.
- Perfil de lectura.
- Edición de nombres, apellidos y avatar.
- Cambio de contraseña.
- Cierre de sesión.

Reglas:

- No implementes registro público.
- No implementes recuperación por email.
- No toques `lib/features/adelanto`, `lib/features/evidencias` ni `lib/features/usuarios_admin`.
- Usa los modelos y el cliente de `lib/core` y `lib/data`.
- Si necesitas un cambio de router, coordina con `flutter-core`.
