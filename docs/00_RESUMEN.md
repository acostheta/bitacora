# Bitácora — Resumen del proyecto

> Documento de orientación rápida. Última actualización: 2026-12-01.

## Qué es Bitácora

Aplicación móvil Flutter para el seguimiento del **Adelanto Progresivo Scout** de la Asociación de Scouts de Venezuela (ASV).

El MVP actual está enfocado en **jóvenes de la rama Tropa**. La app permite ver las etapas, los grupos de requisitos, subir evidencias y consultar el progreso. El adulto y el administrador usan un **backoffice web** (`backoffice/`) para gestionar usuarios, subgrupos, catálogo y evidencias.

## Estado actual

- **Sprint 1:** completado. Documentación, esquema SQL/RLS, seed de Tropa, estructura Flutter, modelos y assets.
- **Sprint 2:** completado. Login, sesión, perfil, cambio de contraseña y guardas por rol.
- **Supabase:** esquema aplicado. Catálogos cargados: **Tropa (4 etapas / 117 pruebas)** y **Manada (6 etapas / 100 pruebas)**. Usuarios demo creados y RLS verificado.
- **Sprint 3:** completado. Inicio, Mi ruta, detalle de requisito, varias fotos/videos por requisito, galería y visor de media.
- **Sprint 4:** pruebas, pulido y build. El panel del adulto sigue diferido en Flutter.
- **Backoffice web:** completado. Next.js + TypeScript conectado al mismo Supabase, con usuarios, subgrupos, catálogo, evidencias en lectura, ficha unificada por joven y auditoría. Ver [07 — Backoffice](07_BACKOFFICE.md).

> El proyecto usa la Management API de Supabase para aplicar migraciones porque la red bloquea la conexión directa a PostgreSQL. El token de administración vive en `.env`, ignorado por Git.

## Alcance del MVP

| Incluido | Fuera de alcance |
|---|---|
| Login con email y contraseña | Registro público |
| Jóvenes de Tropa | Manada, Comunidad y Clan |
| Inicio / Dashboard | Feed social |
| Mi ruta de Tropa (4 etapas, incluye Scout de Bolívar) | Mi ruta de Manada/Clan en la UI |
| Perfil editable | Panel completo del adulto en Flutter |
| Varias fotos y videos por prueba | Panel completo del admin en Flutter |
| Progreso por grupo | Notificaciones push |
| Adulto y admin leen evidencias | Aprobación/rechazo de evidencias |
| Backoffice web (incluye ficha unificada del joven) | Exportación de reportes |

## Roles

- `admin`: gestiona catálogo, usuarios y subgrupos desde el backoffice. Lee evidencias de todas las ramas, sin editarlas.
- `adulto`: gestiona jóvenes y subgrupos de su rama desde el backoffice. Ve evidencias de su rama en solo lectura.
- `joven`: sube evidencias de sus pruebas y ve su propio progreso en la app.

El backoffice es solo para `admin` y `adulto`. Una cuenta de joven no puede ingresar.

> El rol `scouter` fue reemplazado por `adulto`.

## Ramas y subgrupos

| Rol / rama | Subgrupo permitido |
|---|---|
| Joven de Tropa | Patrulla |
| Joven de Comunidad | Equipo |
| Joven de Manada o Clan | Ninguno |
| Adulto | Ninguno |
| Admin | Ninguno |

El catálogo de Adelanto de Manada, Tropa y Clan usa etapas y pruebas. **Comunidad tiene etapas e indicadores de logro, pero no pruebas de Adelanto**; su avance se gestiona en **Mis logros**.

## Flujo de evidencia

1. El joven entra a una prueba de su etapa.
2. Sube una o varias fotos o videos y escribe una descripción obligatoria.
3. La prueba queda **cumplida** automáticamente.
4. El joven, el adulto de su rama y el admin pueden ver las evidencias.
5. No hay aprobación, rechazo ni estados de evidencia.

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
/subgrupos
/subgrupos/:id
/catalogo
/catalogo/:rama
/catalogo/:rama/:etapaId
/catalogo/:rama/:etapaId/:pruebaId
/catalogo/clan/actividades
/evidencias
/evidencias/:id
/auditoria
```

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

- `subgrupos`
- `profiles`
- `etapas`
- `pruebas`
- `evidencias`
- `admin_audit_log` (auditoría del backoffice)

No existe `posts` en el MVP.

## Decisiones clave

1. Solo Tropa en la primera iteración.
2. El joven es el protagonista: no hay aprobación de evidencias.
3. Subir evidencia = prueba cumplida.
4. El adulto solo lee.
5. El admin lee evidencias de todas las ramas, pero no las edita.
6. Sin feed social.
7. Auth solo con email y contraseña.
8. Registro y recuperación de contraseña fuera del MVP.
9. Insignias extraídas de los PDFs de la ASV.
10. Repositorio público `acostheta/bitacora`, licencia MIT.
11. El backoffice vive en `backoffice/`, en el mismo repo y contra el mismo Supabase.
12. `service_role` solo se usa en el servidor del backoffice, nunca en el navegador.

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
- Agregar exportación de progreso y reportes por rama.
- Evaluar despliegue del backoffice (Vercel u otro) con variables de servidor.
- Configurar el feed social solo en Fase 2, si se retoma.
