# Bitácora — Resumen del proyecto

> Documento de orientación rápida. Última actualización: 2026-12-04.

## Qué es Bitácora

Aplicación móvil Flutter para el seguimiento del **Adelanto Progresivo Scout** de la Asociación de Scouts de Venezuela (ASV).

La app permite ver etapas, pruebas e indicadores de logro, subir evidencias y consultar el progreso. Los administradores, adultos y jóvenes líderes usan un **backoffice web** (`backoffice/`) para gestionar unidades, pequeños equipos, usuarios, catálogo y evidencias, y monitorear la ficha de cada joven.

## Estado actual

- **Sprint 1:** completado. Documentación, esquema SQL/RLS, seed de Tropa, estructura Flutter, modelos y assets.
- **Sprint 2:** completado. Login, sesión, perfil, cambio de contraseña y guardas por rol.
- **Supabase:** esquema aplicado. 19 etapas, 217 pruebas y más de 500 indicadores de logro. Usuarios demo creados y RLS verificado.
- **Sprint 3:** completado. Inicio, Mi ruta, detalle de requisito, varias fotos/videos por requisito, galería y visor de media.
- **Sprint 4:** pruebas, pulido y build. El panel del adulto sigue diferido en Flutter.
- **Backoffice web:** completado. Next.js + TypeScript con unidades, pequeños equipos, usuarios, líderes, catálogo, evidencias en lectura, ficha unificada con progreso y logros, Staff privada y auditoría. Ver [07 — Backoffice](07_BACKOFFICE.md).

> El proyecto usa la Management API de Supabase para aplicar migraciones porque la red bloquea la conexión directa a PostgreSQL. El token de administración vive en `.env`, ignorado por Git.

## Alcance del MVP

| Incluido | Fuera de alcance |
|---|---|
| Login con email y contraseña | Feed social |
| Jóvenes de Manada, Tropa, Comunidad y Clan | Aprobación/rechazo de evidencias |
| Auto-registro con unidad y equipo | Panel completo del adulto en Flutter |
| Inicio / Dashboard | Panel completo del admin en Flutter |
| Mi ruta y Mis logros | Notificaciones push |
| Perfil editable | Exportación de reportes |
| Varias fotos y videos por prueba | |
| Adulto, admin y líder leen evidencias | |
| Backoffice de unidades, equipos, usuarios y ficha | |

## Roles

- `admin`: gestiona unidades, catálogo, usuarios y equipos. Lee evidencias de todas las unidades, sin editarlas.
- `adulto`: gestiona jóvenes y equipos de su unidad. Ve evidencias y fichas de su unidad en solo lectura.
- `joven`: sube evidencias de sus pruebas y ve su propio progreso en la app.
- `joven líder`: guía (Tropa) o coordinador (Comunidad). Entra al backoffice en solo lectura para ver su pequeño equipo.

El backoffice es solo para `admin`, `adulto` y jóvenes con liderazgo. Un joven sin liderazgo no puede ingresar.

> El rol `scouter` fue reemplazado por `adulto`.

## Unidades y pequeños equipos

| Perfil | Unidad | Pequeño equipo |
|---|---|---|
| Admin | Staff (privada) | Ninguno |
| Adulto | Obligatoria | Ninguno |
| Joven | Obligatoria | Obligatorio |
| Joven líder | Obligatoria | Obligatorio |

- Puede haber varias unidades del mismo tipo.
- Los tipos son Manada, Tropa, Comunidad, Clan y Soporte.
- Membresía objetivo: Manada 24, Tropa 32, Comunidad 24, Clan 12 jóvenes.
- Cada unidad tiene un equipo “Sin asignar” protegido.
- Soporte agrupa perfiles sin rama y solo la ve el admin.
- Al eliminar un equipo, sus jóvenes pasan a “Sin asignar”.
- **Mi ruta** es el Adelanto Básico: pruebas en Manada/Tropa y actividades en Clan. Comunidad no tiene.
- **Mis logros** es exclusivamente Indicadores de Logro en todas las unidades.
- El catálogo de indicadores es único por unidad y está agrupado por área. Ningún indicador pertenece a una etapa.
- Cada etapa tiene una meta de indicadores y el joven elige del catálogo los que asignará a cada etapa.
- Manada tiene 183 indicadores; Tropa 196; Comunidad 103; Clan 39.
- Una evidencia puede etiquetar a varios miembros y contar para todos ellos (`evidencia_participantes`).

## Flujo de evidencia

1. El joven entra a una prueba de su etapa.
2. Sube una o varias fotos o videos y escribe una descripción obligatoria.
3. Opcionalmente etiqueta a uno o varios miembros de su unidad/patrulla/equipo.
4. La prueba queda **cumplida** automáticamente para el dueño y para los etiquetados.
5. El joven, los etiquetados, el adulto de su unidad, el líder de su equipo y el admin pueden ver las evidencias.
6. No hay aprobación, rechazo ni estados de evidencia.

## Vistas principales

```text
/splash
/login

/joven/inicio
/joven/ruta
/joven/perfil
/joven/perfil/editar
/joven/perfil/password

/joven/prueba/:pruebaId
/joven/evidencia/:evidenciaId

/en-construccion
/rama-no-disponible
```

Backoffice web (`backoffice/`):

```text
/login
/
/usuarios
/usuarios/nuevo
/usuarios/:id
/usuarios/:id/ficha
/unidades
/unidades/:id
/catalogo
/catalogo/:rama
/catalogo/:rama/:etapaId
/catalogo/:rama/:etapaId/:pruebaId
/catalogo/clan/actividades
/evidencias
/evidencias/:id
/auditoria
```

`/subgrupos` redirige a `/unidades`; `/usuarios/:id/progreso` redirige a la ficha.

## Selector de rama en el dashboard

El Inicio tiene tres tarjetas en una fila:

- Manada
- Tropa
- Clan

Al tocarlas cambia el catálogo que muestran **Inicio** y **Mi ruta**.

- Manada: catálogo cargado y conectado.
- Tropa: catálogo actual.
- Clan: catálogo cargado con cuotas por etapa.
- Si la rama seleccionada no es la rama del perfil, las pruebas se muestran en **solo lectura**.

## Mi ruta

Para Tropa son cuatro slides:

1. Aventurero
2. Explorador
3. Pionero
4. **Scout de Bolívar** — máxima insignia

Para Manada son seis slides: Lobato o Lobezna, Huella Fresca, Huella Alerta, Huella Ágil, Huella Libre y Lobo Saltarín.

Cada slide muestra:

- Insignia de la etapa.
- Nombre de la etapa.
- Progreso general.
- Grupos de pruebas.
- `Total n/t`, `Básicas n/t` y `Opcionales requeridas n/t`.
- Check verde cuando las básicas y las opcionales requeridas están completas.
- Pruebas en gris o verde según su estado.
- Cada prueba indica si es **Básica** u **Opcional**.

Navegación con `PageView` estándar: izquierda → siguiente, derecha → anterior.

En el detalle de una prueba:

- Swipe hacia arriba → siguiente prueba de la etapa.
- Swipe hacia abajo → prueba anterior.
- También hay flechas en la barra superior.

## Evidencias

- Una prueba puede tener **varias fotos o videos**.
- El detalle muestra una galería.
- Se pueden agregar más archivos o eliminar uno individual.
- La última evidencia eliminada deja la prueba pendiente.

## Stack

- **Frontend móvil:** Flutter, `flutter_riverpod`, `go_router`.
- **Frontend web:** Next.js 16, TypeScript, Tailwind CSS 4.
- **Multimedia:** `image_picker`, `video_player`, `chewie`, `cached_network_image`.
- **Backend:** Supabase (PostgreSQL, Auth, Storage, RLS).
- **Base de datos:** PostgreSQL con RLS y triggers de validación.

## Modelo de datos

- `unidades`
- `subgrupos` (pequeños equipos)
- `profiles`
- `etapas`
- `pruebas`
- `indicadores_logro`
- `logros_joven`
- `evidencias`
- `admin_audit_log` (auditoría del backoffice)

No existe `posts` en el MVP.

## Decisiones clave

1. El joven es el protagonista: no hay aprobación de evidencias.
2. Subir evidencia = prueba cumplida.
3. Adulto y líder leen; no editan evidencias.
4. El admin lee evidencias de todas las unidades, pero no las edita.
5. Sin feed social.
6. Auth con email y contraseña, con auto-registro por unidad/equipo.
7. Insignias extraídas de los PDFs de la ASV.
8. Repositorio público `acostheta/bitacora`, licencia MIT.
9. El backoffice vive en `backoffice/`, en el mismo repo y contra el mismo Supabase.
10. `service_role` solo se usa en el servidor del backoffice, nunca en el navegador.
11. Los jóvenes pertenecen a una unidad y a un pequeño equipo; los adultos, a una unidad.
12. Staff es una unidad privada para perfiles sin rama; solo la ve el admin.

## Usuarios demo

| Rol | Email | Contraseña |
|---|---|---|
| Joven Tropa | `joven.tropa@bitacora.dev` | `Bitacora123!` |
| Adulto | `adulto@bitacora.dev` | `Bitacora123!` |
| Admin | `admin@bitacora.dev` | `Bitacora123!` |

Se crean con un script local usando `service_role`. Nunca se incluyen claves en Flutter ni en Git.

## Documentos relacionados

- [01 — Arquitectura y stack](01_ARQUITECTURA_Y_STACK.md)
- [02 — Base de datos y RLS](02_BASE_DE_DATOS_Y_RLS.md)
- [03 — Reglas de negocio y catálogo](03_REGLAS_DE_NEGOCIO_Y_CATALOGO.md)
- [04 — Plan de implementación](04_PLAN_DE_IMPLEMENTACION.md)
- [05 — Arquitectura de IA](05_ARQUITECTURA_IA.md)
- [06 — Handoff para nuevo chat](06_HANDOFF.md)
- [07 — Backoffice web](07_BACKOFFICE.md)
- [Adelanto Básico — Tropa](adelanto-basico-tropa.md)

## Pendientes técnicos

- Reinstalar la APK y validar visualmente en un dispositivo desbloqueado.
- Agregar tests automatizados de repositorios contra Supabase.
- Ejecutar pgTAP en un entorno local con Docker.
- Definir `applicationId` de Android y bundle ID de iOS antes de publicar.
- Exportación masiva por unidad (hoy hay CSV por usuario y por ficha).
- Reportes PDF.
- Evaluar protección del deploy del backoffice (Vercel Authentication o allowlist).
- Configurar el feed social solo en Fase 2, si se retoma.
