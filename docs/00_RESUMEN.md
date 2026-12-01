# Bitácora — Resumen del proyecto

> Documento de orientación rápida. Última actualización: 2026-11-30.

## Qué es Bitácora

Aplicación móvil Flutter para el seguimiento del **Adelanto Progresivo Scout** de la Asociación de Scouts de Venezuela (ASV).

El MVP actual está enfocado en **jóvenes de la rama Tropa**. La app permite ver las etapas, los grupos de requisitos, subir evidencias y consultar el progreso. El adulto y el administrador quedan con una pantalla “en construcción” en esta iteración.

## Estado actual

- **Sprint 1:** completado. Documentación, esquema SQL/RLS, seed de Tropa, estructura Flutter, modelos y assets.
- **Sprint 2:** completado. Login, sesión, perfil, cambio de contraseña y guardas por rol.
- **Supabase:** esquema aplicado, seed de Tropa cargado y usuarios demo creados. RLS verificado con usuarios reales.
- **Sprint 3:** completado. Inicio, Mi ruta, detalle de requisito, varias fotos/videos por requisito, galería y visor de media.
- **Sprint 4:** pruebas, pulido y build. El panel del adulto sigue diferido.

> El proyecto usa la Management API de Supabase para aplicar migraciones porque la red bloquea la conexión directa a PostgreSQL. El token de administración vive en `.env`, ignorado por Git.

## Alcance del MVP

| Incluido | Fuera de alcance |
|---|---|
| Login con email y contraseña | Registro público |
| Jóvenes de Tropa | Manada, Comunidad y Clan |
| Inicio / Dashboard | Feed social |
| Mi ruta con 3 etapas de Tropa | Posts, likes y comentarios |
| Perfil editable | Panel completo del adulto |
| Evidencias con foto o video | Panel completo del admin |
| Progreso por grupo | Notificaciones push |
| Adulto lee evidencias de su rama | Aprobación/rechazo de evidencias |

## Roles

- `admin`: gestiona catálogo, usuarios y subgrupos. No navega evidencias.
- `adulto`: gestiona jóvenes y subgrupos de su rama. Ve evidencias de su rama en solo lectura.
- `joven`: sube evidencias de sus pruebas y ve su propio progreso.

> El rol `scouter` fue reemplazado por `adulto`.

## Ramas y subgrupos

| Rol / rama | Subgrupo permitido |
|---|---|
| Joven de Tropa | Patrulla |
| Joven de Comunidad | Equipo |
| Joven de Manada o Clan | Ninguno |
| Adulto | Ninguno |
| Admin | Ninguno |

El catálogo de Adelanto solo existe para `manada`, `tropa` y `clan`. **Comunidad no tiene etapas ni pruebas.**

## Flujo de evidencia

1. El joven entra a un requisito de su etapa.
2. Sube una foto o un video y escribe una descripción obligatoria.
3. La prueba queda **cumplida** automáticamente.
4. El joven y el adulto de su rama pueden ver la evidencia.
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

/joven/requisito/:pruebaId
/joven/evidencia/:evidenciaId

/en-construccion
/rama-no-disponible
```

## Mi ruta (Tropa)

Tres slides, uno por etapa:

1. Aventurero
2. Explorador
3. Pionero

Cada slide muestra:

- Insignia de la etapa.
- Nombre de la etapa.
- Progreso general.
- Grupos de requisitos.
- `Básicos n/t` y `Opcionales n/t` por grupo.
- Check verde cuando todos los básicos del grupo están completos.
- Requisitos en gris o verde según su estado.

Navegación con `PageView` estándar: izquierda → siguiente, derecha → anterior.

## Stack

- **Frontend:** Flutter, `flutter_riverpod`, `go_router`.
- **Multimedia:** `image_picker`, `video_player`, `chewie`, `cached_network_image`.
- **Backend:** Supabase (PostgreSQL, Auth, Storage, RLS).
- **Base de datos:** PostgreSQL con RLS y triggers de validación.

## Modelo de datos

- `subgrupos`
- `profiles`
- `etapas`
- `pruebas`
- `evidencias`

No existe `posts` en el MVP.

## Decisiones clave

1. Solo Tropa en la primera iteración.
2. El joven es el protagonista: no hay aprobación de evidencias.
3. Subir evidencia = prueba cumplida.
4. El adulto solo lee.
5. El admin no navega evidencias.
6. Sin feed social.
7. Auth solo con email y contraseña.
8. Registro y recuperación de contraseña fuera del MVP.
9. Insignias extraídas de los PDFs de la ASV.
10. Repositorio público `acostheta/bitacora`, licencia MIT.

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
- [Adelanto Básico — Tropa](adelanto-basico-tropa.md)

## Pendientes técnicos

- Implementar Sprint 3: Inicio, Mi ruta y evidencias.
- Agregar tests automatizados de repositorios contra Supabase.
- Ejecutar pgTAP en un entorno local con Docker.
- Definir `applicationId` de Android y bundle ID de iOS antes de publicar.
- Configurar el feed social solo en Fase 2, si se retoma.
