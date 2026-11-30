# 05 — Arquitectura de IA y agentes

## 1. Objetivo

Definir cómo se reparte el trabajo entre agentes de OpenCode para construir Bitácora sin pisarse archivos ni romper reglas de negocio.

La idea es que cada agente tenga:

- Un objetivo claro.
- Una carpeta de escritura limitada.
- Un contrato de entrada y salida.
- Criterios de terminado verificables.

## 2. Agentes

Los agentes viven en `.opencode/agents/`.

| Agente | Modo | Responsabilidad | Escritura permitida |
|---|---|---|---|
| `architect` | primary | Planifica, mantiene documentación, valida contratos y revisa entregas | `docs/**`, `AGENTS.md`, `.opencode/**` |
| `db-rls` | subagent | Migraciones, seed, RLS, triggers y tests SQL | `supabase/**`, `scripts/seed_*` |
| `flutter-core` | subagent | Bootstrap, tema, router, Supabase client, enums y modelos | `lib/app/**`, `lib/core/**`, `lib/data/**`, `pubspec.yaml`, `assets/**` |
| `feature-auth` | subagent | Login, sesión, perfil y cambio de contraseña | `lib/features/auth/**` |
| `feature-adelanto` | subagent | Inicio, Mi ruta y progreso | `lib/features/adelanto/**` |
| `feature-evidencias` | subagent | Detalle de requisito, subida y visor | `lib/features/evidencias/**` |
| `feature-admin` | subagent | Usuarios, patrullas, equipos y catálogo | `lib/features/usuarios_admin/**` |
| `qa-security` | subagent | Auditoría, tests, RLS y analyze | Solo lectura; ejecuta tests |
| `scout-domain` | subagent | Valida catálogo y reglas contra los PDFs | Solo lectura |

## 3. Permisos

Reglas generales:

- `architect` no escribe código de app.
- `db-rls` no escribe Flutter.
- `flutter-core` no escribe features.
- Cada agente de feature solo escribe su carpeta.
- `qa-security` no edita archivos.
- `scout-domain` no edita archivos.
- Ningún agente usa `service_role` en Flutter.
- Ningún agente desactiva RLS.
- Ningún agente borra tablas o columnas sin aprobación explícita.

## 4. Flujo de trabajo

```text
architect
   │
   ├── db-rls ──────────────► qa-security
   │
   ├── flutter-core ────────► qa-security
   │
   ├── feature-auth ────────► qa-security
   ├── feature-adelanto ────► qa-security
   ├── feature-evidencias ──► qa-security
   └── feature-admin ───────► qa-security
```

### Orden recomendado

1. `architect` fija alcance y criterios.
2. `db-rls` implementa esquema, seed y RLS.
3. `qa-security` valida SQL.
4. `flutter-core` crea contratos, enums y modelos.
5. `qa-security` valida analyze.
6. Los agentes de feature implementan en orden.
7. `qa-security` corre la batería final.
8. `architect` actualiza el checklist y cierra el sprint.

### Paralelismo

Solo se permite paralelismo cuando dos agentes no comparten archivos:

- `feature-adelanto` y `feature-evidencias` pueden trabajar en paralelo si los modelos y providers compartidos ya están congelados.
- `feature-auth` y `feature-admin` pueden solaparse si no tocan el router.
- `db-rls` nunca corre en paralelo con cambios de modelos.

## 5. Handoff entre agentes

Cada subagente debe devolver:

- Archivos creados o modificados.
- Comandos ejecutados.
- Resultado de tests.
- Decisiones tomadas.
- Riesgos o pendientes.
- Próximo paso sugerido.

El agente padre no debe asumir que el trabajo está bien solo porque el subagente terminó. `qa-security` es el gate.

## 6. Guardrails

- No secrets en el repositorio.
- `.env` siempre ignorado.
- `service_role` solo en scripts locales y Edge Functions.
- RLS activo en todas las tablas.
- Buckets de evidencias privados.
- URLs firmadas para media privada.
- Validaciones críticas en PostgreSQL, no solo en Flutter.
- Textos de UI en español.
- Fechas UTC en base; formato local en pantalla.
- `dart format` y `flutter analyze` antes de cada handoff.
- No introducir `posts` ni feed sin actualizar el alcance.

## 7. Skills y comandos propuestos

### Skills

- `supabase-rls`: cómo escribir migraciones, políticas y tests pgTAP.
- `flutter-feature`: plantilla de feature con Riverpod, repositorio y pantallas.
- `scout-catalog`: cómo transformar los PDFs/MD en filas de catálogo.
- `evidence-upload`: flujo de `image_picker`, Storage y registro en base.

### Comandos

- `/sprint-status`: revisa el checklist del sprint actual.
- `/rls-audit`: audita políticas y pruebas por rol.
- `/seed-check`: verifica conteos del catálogo de Tropa.
- `/handoff`: resume archivos, tests y pendientes.

## 8. Definición de terminado

Un agente termina cuando:

- El código compila.
- `flutter analyze` pasa.
- Los tests relevantes pasan.
- La documentación quedó actualizada.
- No hay secretos.
- El handoff incluye archivos, comandos y riesgos.

## 9. Uso en esta iteración

Para el Sprint 1 se usan:

1. `architect` para documentación y coordinación.
2. `db-rls` para migraciones, seed y RLS.
3. `flutter-core` para estructura, enums y modelos.
4. `qa-security` para validar.
5. `scout-domain` para revisar conteos y textos del catálogo.

`feature-*` se activan a partir del Sprint 2.
