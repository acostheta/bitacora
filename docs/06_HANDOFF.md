# 06 — Handoff para retomar en un nuevo chat

> Usá este archivo como punto de entrada si abrís Bitácora en otra sesión.
> Última actualización: 2026-12-04.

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
- Registro público directo con unidad y pequeño equipo; sin confirmación de correo.
- El joven elige su unidad y equipo (incluido “Sin asignar”) al registrarse.
- Si no hay unidad válida, cae en Staff inactivo.
- Recuperación de contraseña por código de 6 dígitos.
- Perfiles, edición y cambio de contraseña.
- Guardas por rol y rama.
- Catálogo de Tropa:
  - Aventurero.
  - Explorador.
  - Pionero.
  - **Scout de Bolívar** como cuarta slide de máxima insignia.
- 19 etapas, 217 pruebas, 204 actividades de Clan y 521 indicadores de logro:
  - Manada: 6 etapas / 100 pruebas / 183 indicadores.
  - Tropa: 4 etapas / 117 pruebas / 196 indicadores.
  - Comunidad: 4 etapas / 103 indicadores.
  - Clan: 5 etapas / 204 actividades / 39 indicadores.
- Clan:
  - 5 etapas con cuotas por etapa.
  - 3 áreas, 17 subáreas y 204 actividades compartidas.
  - Cada etapa define básicas, opcionales y personales requeridas.
  - Catálogo de Clan navegable desde Inicio y Mi ruta.
  - Evidencias de Clan con varias fotos o videos por actividad.
  - Progreso por etapa con básicas, opcionales y personales.
  - Actividades personales para Fundador y Rover Ciudadano.
- Ruta de jóvenes habilitada para Manada, Tropa, Comunidad y Clan.
- Selector de rama conectado a Inicio y Mi ruta para Manada, Tropa, Comunidad y Clan.
- Vista de solo lectura para ramas que no son la del perfil.
- Tema por unidad: Manada amarillo, Tropa verde, Comunidad azul, Clan rojo, Adultos vinotinto.
- Insignias de Manada extraídas del PDF y cargadas en `assets/insignias/manada/`.
- Evidencias con varias fotos y videos por prueba.
- Evidencias compartidas: se puede etiquetar a varios miembros y la prueba cuenta para todos.
- Galería, visor, eliminación individual y reemplazo.
- “Mis logros” dedicado exclusivamente a los indicadores de logro, con fechas meta/reales y nota.
- “Mi ruta” dedicada a las pruebas/actividades del Adelanto Progresivo.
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
  - Login para admin, adulto y joven líder; rechazo de joven sin liderazgo.
  - Unidades: CRUD en tabla con filtro, orden, edición y eliminación con doble verificación.
  - Nombre visible = Tipo + Nombre (ej. Tropa Moriche, Manada Tipuro).
  - Lugar, hora y día de reunión por unidad; sábado por defecto.
  - Tipo Soporte, además de Manada/Tropa/Comunidad/Clan.
  - Membresía por meta de jóvenes: 24/32/24/12.
  - Detalle de unidad con ID, adultos, jóvenes, membresía, usuarios (edad y etapa de adelanto) y equipos.
  - Pequeños equipos: CRUD por admin y adulto de la unidad; "Sin asignar" protegido.
  - Pequeños equipos visibles solo en Tropa y Comunidad; Manada y Clan no los muestran.
  - Soporte: unidad privada para perfiles sin rama, solo visible para admin.
  - Usuarios: alta, rol, unidad, equipo, liderazgo, estado y reset de contraseña; tabla con edad y etapa.
  - Adulto: jóvenes de su unidad; puede activar, asignar equipo y dar el rol de Guía/Coordinador. Vista Jóvenes sin columna Alta. líder: jóvenes de su equipo.
  - Evidencias: solo lectura por unidad/equipo, con URLs firmadas.
  - Ficha en dos pestañas: Adelanto básico e Indicadores de Logro.
  - Catálogo: etapas/pruebas de Manada/Tropa/Clan, actividades de Clan e indicadores de logro.
  - Filtros por unidad, equipo, rol y estado.
  - Exportación CSV de usuarios y ficha por alcance.
  - Auditoría de acciones sensibles.
  - Tests de progreso con `node:test`.
  - Migraciones `0011` a `0021` aplicadas.

### Diferido

- Panel completo del adulto en Flutter (el backoffice web lo cubre).
- Exportación masiva por unidad y reportes PDF.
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
supabase/migrations/0016_indicadores_logro.sql
supabase/migrations/0017_seed_indicadores_logro.sql
supabase/migrations/0018_comunidad_etapas.sql
supabase/migrations/0019_seed_comunidad_logros.sql
supabase/migrations/0020_unidades_equipos.sql
supabase/migrations/0021_self_signup_unidad.sql
supabase/migrations/0022_fechas_metas.sql
supabase/migrations/0023_evidencias_compartidas.sql
supabase/migrations/0024_indicadores_por_unidad.sql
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
- Una evidencia puede compartirse con varios miembros de la unidad/patrulla/equipo y cuenta para todos.
- El dueño de la evidencia es el único que puede etiquetar o eliminar; los etiquetados solo leen.
- “Mis logros” usa solo indicadores de logro; las pruebas y actividades se trabajan en “Mi ruta”.
- El catálogo de indicadores es único por unidad. Ningún indicador pertenece a una etapa.
- Cada etapa tiene una meta de indicadores; la suma de metas iguala el catálogo.
- El joven asigna indicadores del catálogo a las etapas. Las etapas futuras solo se reservan con fecha meta.
- Un indicador solo se usa una vez por joven. Todos los indicadores deben cumplirse.
- Si se desmarca una etapa ya completa, se reabre y las posteriores se bloquean.
- El adulto solo lee evidencias y fichas de su unidad.
- El joven líder solo lee evidencias y fichas de su pequeño equipo.
- El admin lee evidencias de todas las unidades, sin editarlas.
- Comunidad tiene etapas e indicadores de logro; no pruebas.
- Staff es privada y solo la ve el admin.
- Todos los jóvenes tienen unidad y equipo; los adultos, unidad.
- Al eliminar un equipo, sus jóvenes pasan a “Sin asignar”.
- `scouter` se llama `adulto`.
- El total de un grupo cuenta básicas + opcionales requeridas.
- Scout de Bolívar usa `grupo_minimo = 2` en sus grupos electivos.
- El feed social no está implementado.
- El backoffice mantiene la regla: admin, adulto y líder solo lectura de evidencias.
- El backoffice usa el mismo Supabase y el mismo RLS.
- El líder de Tropa se llama Guía; el de Comunidad, Coordinador.
- `service_role` solo vive en el servidor del backoffice.

## Últimos commits

```text
946a9bf feat(backoffice): add indicator catalog and CSV reports
8726178 feat: add units, teams and leader access
27c694c feat: split comunidad indicators across four stages
5566a0f feat(backoffice): unify young person progress and evidence
```

Repo: <https://github.com/acostheta/bitacora>

## Pendientes y advertencias

- Hay cambios sin commitear de iconos y configuración Android que no forman parte de esta implementación. Revisarlos antes de commitear.
- pgTAP no se ejecutó localmente; la matriz RLS se validó por API con usuarios reales.
- Falta validar visualmente en un dispositivo desbloqueado.
- Antes de publicar, definir `applicationId` de Android y bundle ID de iOS.

## Próximo paso sugerido

1. Validar el backoffice desplegado con admin, adulto y guía.
2. Agregar exportación masiva por unidad (CSV/PDF).
3. Validar el auto-registro con unidades/equipos en el teléfono.
4. Después: notificaciones o pulido/release.
