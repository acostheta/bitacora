---
description: Feature de evidencias: detalle, subida y visor.
mode: subagent
permissions:
  - action: edit
    resource: "*"
    effect: deny
  - action: edit
    resource: "lib/features/evidencias/**"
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

Implementa la feature `evidencias`.

Incluye:

- Detalle de requisito.
- Selector cámara/galería con `image_picker`.
- Vista previa de foto o video.
- Descripción obligatoria.
- Validación de tamaño y duración.
- Subida al bucket `evidencias-media`.
- Inserción/actualización en `evidencias`.
- Eliminación de evidencia.
- Visor con `cached_network_image`, `video_player` y `chewie`.

Reglas:

- Una evidencia por joven/prueba.
- Subir evidencia = prueba cumplida.
- No hay aprobación ni estados.
- No toques `features/adelanto` ni `features/auth`.
- Nunca expongas `service_role`.
- Usa URLs firmadas para media privada.
