# 06 — Handoff para retomar en un nuevo chat

> Usá este archivo como punto de entrada si abrís Bitácora en otra sesión.
> Última actualización: 2026-12-01.

## Cómo retomar

En el nuevo chat, pedí:

```text
Leé AGENTS.md, docs/00_RESUMEN.md, docs/03_REGLAS_DE_NEGOCIO_Y_CATALOGO.md,
docs/04_PLAN_DE_IMPLEMENTACION.md y docs/06_HANDOFF.md.
Después continuá desde el punto “Próximo paso”.
```

El agente también debería leer `AGENTS.md` automáticamente al abrir el proyecto.

## Estado actual

### Completado

- Documentación 00 a 07.
- Arquitectura de agentes en `.opencode/agents/`.
- Supabase conectado y esquema aplicado.
- Auth con email y contraseña.
- Registro público directo con rama; sin confirmación de correo.
- El joven elige su rama al registrarse y la cuenta se activa automáticamente.
- Recuperación de contraseña por código de 6 dígitos.
- Perfiles, edición y cambio de contraseña.
- Guardas por rol y rama.
- Catálogo de Tropa:
  - Aventurero.
  - Explorador.
  - Pionero.
  - **Scout de Bolívar** como cuarta slide de máxima insignia.
- 15 etapas, 217 pruebas y 204 actividades de Clan:
  - Tropa: 4 etapas / 117 pruebas.
  - Manada: 6 etapas / 100 pruebas.
  - Clan: 5 etapas / 204 actividades.
- Clan:
  - 5 etapas con cuotas por etapa.
  - 3 áreas, 17 subáreas y 204 actividades compartidas.
  - Cada etapa define básicas, opcionales y personales requeridas.
  - Catálogo de Clan navegable desde Inicio y Mi ruta.
  - Evidencias de Clan con varias fotos o videos por actividad.
  - Progreso por etapa con básicas, opcionales y personales.
  - Actividades personales para Fundador y Rover Ciudadano.
- Ruta de jóvenes habilitada para Manada, Tropa y Clan.
- Selector de rama conectado a Inicio y Mi ruta para Tropa, Manada y Clan.
- Vista de solo lectura para ramas que no son la del perfil.
- Tema por unidad: Manada amarillo, Tropa verde, Comunidad azul, Clan rojo, Adultos vinotinto.
- Insignias de Manada extraídas del PDF y cargadas en `assets/insignias/manada/`.
- Evidencias con varias fotos y videos por prueba.
- Galería, visor, eliminación individual y reemplazo.
- Swipe vertical en el detalle de prueba:
  - Arriba: siguiente.
  - Abajo: anterior.
- Contadores por grupo:
  - Total.
  - Básicas.
  - Opcionales requeridas.
- Terminología “prueba” en la interfaz.
- RLS verificado con usuarios reales.
- Backoffice web en `backoffice/` (Next.js + TypeScript):
  - Login para admin y adulto; rechazo de cuentas de joven.
  - Usuarios: listado, filtros, alta, edición de rol/rama/subgrupo/estado, reset de contraseña.
  - Adulto: jóvenes de su rama, activación y asignación de subgrupo.
  - Subgrupos: CRUD por rol y rama.
  - Catálogo: CRUD de etapas y pruebas, cuotas de Clan y actividades en solo lectura.
  - Evidencias: solo lectura para admin y adulto, con URLs firmadas.
  - Ficha unificada del joven: progreso, grupos, cuotas de Clan y evidencias agrupadas por prueba/actividad, con filtros por etapa, prueba y tipo de archivo.
  - Filtro por subgrupo en usuarios.
  - Auditoría de acciones sensibles.
  - Tests de progreso con `node:test`.
  - Migraciones `0011` a `0013` aplicadas.

### Diferido

- Panel completo del adulto en Flutter (el backoffice web lo cubre).
- Exportación de reportes del backoffice.
- Feed social y posts.
- Notificaciones push.

## Supabase

- Proyecto: `bitacora`
- Ref: `owwworznnpayxzapqffd`
- URL: `https://owwworznnpayxzapqffd.supabase.co`
- Región: `us-east-2`

Migraciones:

```text
supabase/migrations/0001_initial_schema.sql
supabase/migrations/0002_seed_tropa.sql
supabase/migrations/0003_seed_scout_bolivar.sql
supabase/migrations/0004_allow_multiple_evidencias.sql
supabase/migrations/0005_rename_pruebas_group.sql
supabase/migrations/0006_seed_manada.sql
supabase/migrations/0007_catalog_read_cross_rama.sql
supabase/migrations/0008_manada_insignias.sql
supabase/migrations/0009_seed_clan.sql
supabase/migrations/0010_clan_evidencias.sql
supabase/migrations/0011_admin_audit.sql
supabase/migrations/0012_adulto_gestion_jovenes.sql
supabase/migrations/0013_catalogo_delete_guards.sql
supabase/migrations/0014_self_signup_rama.sql
supabase/migrations/0015_admin_evidencias.sql
```

Aplicar cambios:

```powershell
python scripts/apply_supabase_api.py
```

Ese script usa `SUPABASE_ACCESS_TOKEN` desde `.env` y la Management API. No necesita conexión directa a PostgreSQL.

`.env` está ignorado por Git y contiene:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`
- `SUPABASE_ACCESS_TOKEN`
- `SMTP_HOST`
- `SMTP_PORT`
- `SMTP_USER`
- `SMTP_PASS`
- `SMTP_SENDER_EMAIL`
- `SMTP_SENDER_NAME`

Nunca commitear `.env`.

## Usuarios demo

| Rol | Email | Contraseña |
|---|---|---|
| Joven Tropa | `joven.tropa@bitacora.dev` | `Bitacora123!` |
| Joven Manada | `joven.manada@bitacora.dev` | `Bitacora123!` |
| Joven Clan | `joven.clan@bitacora.dev` | `Bitacora123!` |
| Adulto Tropa | `adulto@bitacora.dev` | `Bitacora123!` |
| Adulto Clan | `adulto.clan@bitacora.dev` | `Bitacora123!` |
| Admin | `admin@bitacora.dev` | `Bitacora123!` |

Crear o actualizar:

```powershell
python scripts/seed_demo_users.py
```

## Comandos útiles

```powershell
flutter analyze
flutter test
.\scripts\run_dev.ps1
flutter build apk --debug
python scripts/apply_supabase_api.py
python scripts/seed_demo_users.py

# Backoffice
python scripts/setup_backoffice_env.py
cd backoffice
npm run dev
npm run lint
npm test
npm run build
```

## Estado del dispositivo

- La APK compila.
- La última instalación quedó pendiente porque el teléfono se desconectó de ADB.
- Para instalar:

```powershell
adb install -r build\app\outputs\flutter-apk\app-debug.apk
```

## Reglas importantes

- El joven es el protagonista: no hay aprobación de evidencias.
- Subir una evidencia marca la prueba como cumplida.
- Una prueba puede tener varias evidencias.
- El adulto solo lee evidencias de su rama.
- El admin lee evidencias de todas las ramas, sin editarlas.
- Comunidad no tiene catálogo.
- `scouter` se llama `adulto`.
- El total de un grupo cuenta básicas + opcionales requeridas.
- Scout de Bolívar usa `grupo_minimo = 2` en sus grupos electivos.
- El feed social no está implementado.
- El backoffice mantiene la regla: admin y adulto solo lectura de evidencias.
- El backoffice usa el mismo Supabase y el mismo RLS.
- `service_role` solo vive en el servidor del backoffice.

## Últimos commits

```text
50a129d feat: refine optional totals, swipe navigation and prueba terminology
1ddab56 feat: add scout de bolivar and multiple evidence photos
59a315f feat: sprint 3 inicio, mi ruta and evidence upload
```

Repo: <https://github.com/acostheta/bitacora>

## Pendientes y advertencias

- Hay cambios sin commitear de iconos y configuración Android que no forman parte de esta implementación. Revisarlos antes de commitear.
- pgTAP no se ejecutó localmente; la matriz RLS se validó por API con usuarios reales.
- Falta validar visualmente en un dispositivo desbloqueado.
- Antes de publicar, definir `applicationId` de Android y bundle ID de iOS.

## Próximo paso sugerido

1. Probar el backoffice en local con admin y adulto (`cd backoffice; npm run dev`).
2. Agregar exportación de progreso por rama (CSV/PDF).
3. Validar la carga de evidencias y el progreso de Clan en el teléfono.
4. Después: despliegue del backoffice, notificaciones o pulido/release.
