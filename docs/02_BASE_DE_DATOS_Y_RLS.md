# 02 — Base de datos y RLS

## 1. Diagrama entidad-relación

> El diagrama base no incluye `unidades`, `indicadores_logro` ni `logros_joven`; ver las secciones 3 y 4.

```mermaid
erDiagram
    auth_users ||--|| profiles : "1 a 1"
    subgrupos ||--o{ profiles : "agrupa"
    etapas ||--o{ pruebas : "contiene"
    pruebas ||--o{ evidencias : "se evidencia"
    etapas ||--o{ clan_actividades_personales : "permite"
    clan_actividades ||--o{ evidencias : "se evidencia"
    clan_actividades_personales ||--o{ evidencias : "se evidencia"
    profiles ||--o{ evidencias : "sube"

    auth_users {
        uuid id PK
        text email
    }

    profiles {
        uuid id PK
        text nombres
        text apellidos
        text email
        date fecha_nacimiento
        text avatar_url
        rol_usuario rol
        rama_scout rama
        uuid subgrupo_id FK
        boolean activo
    }

    subgrupos {
        uuid id PK
        text nombre
        tipo_subgrupo tipo
        rama_scout rama
    }

    etapas {
        uuid id PK
        rama_scout rama
        text codigo
        text nombre
        integer orden
        boolean es_maxima_insignia
        text insignia_asset
    }

    pruebas {
        uuid id PK
        uuid etapa_id FK
        text grupo
        text nombre
        text descripcion
        tipo_prueba tipo
        integer orden
        integer grupo_orden
    }

    evidencias {
        uuid id PK
        uuid joven_id FK
        uuid prueba_id FK
        uuid clan_etapa_id FK
        uuid clan_actividad_id FK
        uuid clan_personal_id FK
        text media_path
        tipo_media media_tipo
        text descripcion
    }

    clan_actividades {
        uuid id PK
        text area
        text subarea
        text nombre
        text descripcion
        tipo_prueba tipo
    }

    clan_actividades_personales {
        uuid id PK
        uuid joven_id FK
        uuid etapa_id FK
        text nombre
        text descripcion
    }
```

No existe la tabla `posts`: el feed social quedó fuera del MVP.

## 2. ENUMs

```sql
create type public.rol_usuario as enum ('admin', 'adulto', 'joven');
create type public.rama_scout as enum ('manada', 'tropa', 'comunidad', 'clan');
create type public.tipo_subgrupo as enum ('patrulla', 'equipo');
create type public.tipo_prueba as enum ('basico', 'opcional');
create type public.tipo_media as enum ('foto', 'video');
```

## 3. Tablas

### `unidades`

| Columna | Tipo | Regla |
|---|---|---|
| `id` | uuid | PK |
| `nombre` | text | puede repetirse entre unidades; se distingue por `tipo` |
| `tipo` | rama_scout | `manada`, `tropa`, `comunidad` o `clan`; null en Soporte |
| `es_staff` | boolean | solo una unidad Soporte, privada |
| `lugar_reunion` | text | lugar habitual de reunión, opcional |
| `hora_reunion` | time | hora habitual de reunión, opcional |
| `dia_reunion` | dia_semana | día habitual de reunión; por defecto `sabado` |
| `created_at` / `updated_at` | timestamptz | auditoría |

- Puede haber varias unidades del mismo tipo.
- El tipo no se cambia después de crear la unidad.
- Al crear una unidad se crea su equipo “Sin asignar”.
- La membresía no se guarda: se calcula en el backoffice con jóvenes registrados / meta del tipo (Manada 24, Tropa 32, Comunidad 24, Clan 12; Soporte sin meta).

### `subgrupos` (pequeños equipos)

| Columna | Tipo | Regla |
|---|---|---|
| `id` | uuid | PK |
| `unidad_id` | uuid | FK a `unidades`, obligatorio |
| `nombre` | text | no vacío |
| `tipo` | tipo_subgrupo | `patrulla` o `equipo` |
| `rama` | rama_scout | derivada de la unidad; null en Staff |
| `es_sin_asignar` | boolean | uno por unidad, protegido |
| `created_at` / `updated_at` | timestamptz | auditoría |

Restricciones:

- `unique (unidad_id, lower(nombre))`.
- Un solo `es_sin_asignar` por unidad.
- Al borrar un equipo, sus perfiles pasan al “Sin asignar” de la unidad.

### `profiles`

| Columna | Tipo | Regla |
|---|---|---|
| `id` | uuid | PK, FK a `auth.users(id)` |
| `nombres` | text | no vacío |
| `apellidos` | text | puede estar vacío |
| `email` | text | formato válido, único por `lower(email)` |
| `fecha_nacimiento` | date | opcional |
| `avatar_url` | text | opcional |
| `rol` | rol_usuario | default `joven` |
| `rama` | rama_scout | sincronizada desde la unidad; null en Staff |
| `unidad_id` | uuid | FK a `unidades`, obligatorio |
| `subgrupo_id` | uuid | FK a `subgrupos`; obligatorio para jóvenes |
| `es_lider` | boolean | solo jóvenes de Tropa/Comunidad |
| `activo` | boolean | default `false` |
| `created_at` / `updated_at` | timestamptz | auditoría |

Reglas:

- Admin: pertenece a Staff, sin equipo, sin liderazgo.
- Adulto: unidad obligatoria, sin equipo, sin liderazgo.
- Joven: unidad y equipo obligatorios.
- Joven líder: `es_lider = true` solo en Tropa o Comunidad.
- Manada y Clan no admiten liderazgo.
- Un joven en Staff existe solo para cuentas pendientes y queda inactivo.

### `etapas`

| Columna | Tipo | Regla |
|---|---|---|
| `id` | uuid | PK |
| `rama` | rama_scout | solo `manada`, `tropa`, `clan` |
| `codigo` | text | único por rama |
| `nombre` | text | no vacío |
| `descripcion` | text | opcional |
| `orden` | integer | > 0, único por rama |
| `es_maxima_insignia` | boolean | default false |
| `insignia_asset` | text | ruta del asset local |
| `indicadores_requeridos` | integer | meta total de indicadores de la etapa |
| `created_at` / `updated_at` | timestamptz | auditoría |

Comunidad tiene 4 etapas (Peregrino, Precursor, Viajero y Caminante Visionario) y no tiene pruebas de Adelanto Básico. Todas las unidades usan indicadores de logro en `Mis logros`.

La suma de `indicadores_requeridos` de todas las etapas de una rama debe ser igual al total del catálogo de `indicadores_logro` de esa rama.

### `pruebas`

| Columna | Tipo | Regla |
|---|---|---|
| `id` | uuid | PK |
| `etapa_id` | uuid | FK a `etapas`, cascade |
| `grupo` | text | bloque temático |
| `nombre` | text | título corto |
| `descripcion` | text | requisito completo |
| `tipo` | tipo_prueba | `basico` u `opcional` |
| `orden` | integer | orden global dentro de la etapa |
| `grupo_orden` | integer | orden del grupo |
| `grupo_minimo` | integer | opcionales requeridas del grupo; `0` = solo básicas |
| `created_at` / `updated_at` | timestamptz | auditoría |

Restricciones:

- `unique (etapa_id, grupo, nombre)`.
- `unique (etapa_id, orden)`.

### `indicadores_logro`

| Columna | Tipo | Regla |
|---|---|---|
| `id` | uuid | PK |
| `rama` | rama_scout | `manada`, `tropa`, `comunidad` o `clan` |
| `area` | text | área de desarrollo |
| `area_orden` | integer | orden del área |
| `orden` | integer | orden dentro del área |
| `descripcion` | text | indicador |
| `created_at` / `updated_at` | timestamptz | auditoría |

- Catálogo único por unidad; no tiene `etapa_id`.
- `unique (rama, area, orden)`.
- Manada usa las etapas 1 y 2 del documento IL; Tropa las etapas 3 y 4; Comunidad la etapa 5; Clan la etapa 6.
- Totales: Manada 183, Tropa 196, Comunidad 103, Clan 39.

### `logros_joven`

| Columna | Tipo | Regla |
|---|---|---|
| `id` | uuid | PK |
| `joven_id` | uuid | FK a `profiles`, cascade |
| `indicador_id` | uuid | FK a `indicadores_logro`, cascade |
| `etapa_id` | uuid | FK a `etapas`, cascade |
| `fecha_meta` | date | fecha objetivo |
| `fecha_real` | date | fecha de cumplimiento |
| `nota` | text | opcional |
| `created_at` | timestamptz | auditoría |

- `unique (joven_id, indicador_id)`: un indicador solo se usa una vez por joven.
- El joven asigna el indicador a una etapa. La etapa debe ser de su misma rama.
- La cantidad de indicadores asignados a una etapa no puede superar `etapas.indicadores_requeridos`.
- Las etapas futuras solo se reservan con `fecha_meta`; `fecha_real` se registra cuando la etapa es la actual.
- Un trigger valida rama, etapa, autoría y capacidad.

### `evidencias`

| Columna | Tipo | Regla |
|---|---|---|
| `id` | uuid | PK |
| `joven_id` | uuid | FK a `profiles`, cascade |
| `prueba_id` | uuid | FK a `pruebas`, cascade. Nulo en evidencias de Clan |
| `clan_etapa_id` | uuid | FK a `etapas`, cascade. Nulo en evidencias de Manada/Tropa |
| `clan_actividad_id` | uuid | FK a `clan_actividades`, cascade |
| `clan_personal_id` | uuid | FK a `clan_actividades_personales`, cascade |
| `media_path` | text | ruta en Storage |
| `media_tipo` | tipo_media | `foto` o `video` |
| `descripcion` | text | obligatoria |
| `created_at` / `updated_at` | timestamptz | auditoría |

Restricciones:

- No hay restricción única por `(joven_id, prueba_id)`: una prueba puede tener **varias evidencias**.
- Cada fila representa un archivo (foto o video).
- `num_nonnulls(prueba_id, clan_actividad_id, clan_personal_id) = 1`: una evidencia apunta a una prueba, a una actividad de Clan o a una actividad personal.
- `prueba_id` y `clan_etapa_id` son mutuamente excluyentes.
- No hay columna de estado: la existencia de al menos una fila significa que la prueba o actividad está cumplida.
- Índices no únicos por joven/prueba y joven/etapa de Clan para acelerar galerías y progreso.
- Desde la migración `0013`, los FK de evidencias hacia pruebas, etapas de Clan, actividades y actividades personales usan `on delete restrict`. Una prueba o etapa con evidencias no se puede borrar.

### `evidencia_participantes`

| Columna | Tipo | Regla |
|---|---|---|
| `id` | uuid | PK |
| `evidencia_id` | uuid | FK a `evidencias`, cascade |
| `joven_id` | uuid | FK a `profiles`, cascade |
| `created_at` | timestamptz | auditoría |

- `unique (evidencia_id, joven_id)`.
- Una evidencia compartida cuenta para el dueño y para todos los jóvenes etiquetados.
- El dueño solo puede etiquetar jóvenes activos de su misma unidad/patrulla/equipo, según la rama.
- Un joven no puede etiquetarse a sí mismo.
- El dueño puede insertar y borrar etiquetas; los etiquetados solo pueden leer las suyas.
- El trigger `validar_evidencia_participante` valida rama, unidad, patrulla, equipo y autoría.
- Las políticas usan funciones `security definer` para evitar recursión entre `evidencias` y `evidencia_participantes`.

### `clan_actividades_personales`

| Columna | Tipo | Regla |
|---|---|---|
| `id` | uuid | PK |
| `joven_id` | uuid | FK a `profiles`, cascade |
| `etapa_id` | uuid | FK a `etapas`, cascade |
| `nombre` | text | obligatorio |
| `descripcion` | text | obligatoria |
| `created_at` / `updated_at` | timestamptz | auditoría |

- Solo aplican a etapas de Clan con cuota de personales (Fundador y Rover Ciudadano).
- `unique (joven_id, etapa_id, lower(nombre))`.
- Una actividad personal cuenta para el progreso solo cuando tiene al menos una evidencia.

### `admin_audit_log`

| Columna | Tipo | Regla |
|---|---|---|
| `id` | uuid | PK |
| `actor_id` | uuid | FK a `profiles`, `on delete set null` |
| `actor_email` | text | email del actor al momento de la acción |
| `accion` | text | identificador, por ejemplo `usuario.crear` |
| `entidad` | text | tabla afectada |
| `entidad_id` | text | id de la fila afectada |
| `detalle` | jsonb | antes/después y datos relevantes |
| `created_at` | timestamptz | fecha de la acción |

- Solo el `service_role` inserta registros.
- RLS permite leer únicamente al `admin`.
- No guarda contraseñas ni tokens.

## 4. Funciones y triggers

### Funciones auxiliares

| Función | Retorna | Uso |
|---|---|---|
| `current_rol()` | rol_usuario | Rol del usuario autenticado |
| `current_rama()` | rama_scout | Rama del usuario autenticado |
| `current_unidad()` | uuid | Unidad del perfil autenticado |
| `current_equipo()` | uuid | Pequeño equipo del perfil autenticado |
| `is_admin()` | boolean | Atajo de rol |
| `is_adulto()` | boolean | Atajo de rol |
| `is_joven()` | boolean | Atajo de rol |
| `is_lider()` | boolean | Joven con `es_lider` |
| `puede_ver_joven(uuid)` | boolean | Autor, admin, adulto de la unidad o líder del equipo |
| `puede_ver_evidencia(uuid)` | boolean | Delega en `puede_ver_joven` |
| `unidades_registro()` | tabla | Unidades/equipos para auto-registro, sin Staff |
| `prueba_pertenece_a_rama(uuid, rama_scout)` | boolean | Validación de catálogo |

Todas son `security definer` y `stable` para evitar recursión de RLS.

### Triggers

| Trigger | Tabla | Acción |
|---|---|---|
| `on_auth_user_created` | `auth.users` | Crea el perfil al registrarse |
| `on_auth_user_email_updated` | `auth.users` | Sincroniza el email |
| `profiles_set_updated_at` | `profiles` | Actualiza `updated_at` |
| `profiles_validar_subgrupo` | `profiles` | Valida unidad, equipo, rama y liderazgo |
| `profiles_proteger_campos` | `profiles` | Protege rol, unidad, rama, liderazgo y email. El adulto puede cambiar equipo y estado de jóvenes de su unidad |
| `unidades_set_updated_at` | `unidades` | Actualiza `updated_at` |
| `unidades_crear_equipo_sin_asignar` | `unidades` | Crea el equipo “Sin asignar” |
| `subgrupos_reasignar_antes_borrar` | `subgrupos` | Reasigna jóvenes a “Sin asignar” |
| `subgrupos_set_updated_at` | `subgrupos` | Actualiza `updated_at` |
| `etapas_set_updated_at` | `etapas` | Actualiza `updated_at` |
| `pruebas_set_updated_at` | `pruebas` | Actualiza `updated_at` |
| `evidencias_set_updated_at` | `evidencias` | Actualiza `updated_at` |
| `evidencias_validar` | `evidencias` | Valida joven activo, rama, prueba o actividad de Clan |
| `clan_personales_set_updated_at` | `clan_actividades_personales` | Actualiza `updated_at` |
| `clan_personales_validar` | `clan_actividades_personales` | Valida joven de Clan, etapa y autoría |

## 5. Matriz RLS

| Tabla | Admin | Adulto | Joven líder | Joven |
|---|---|---|---|---|
| `unidades` | CRUD total | Lee su unidad | Lee su unidad | Lee su unidad |
| `subgrupos` | CRUD total | CRUD de su unidad | Lee su unidad | Lee su unidad |
| `profiles` | CRUD total | Lee jóvenes de su unidad; edita equipo/estado | Lee jóvenes de su equipo | Lee y edita sus datos básicos |
| `etapas` | CRUD total | Lee catálogo | Lee catálogo | Lee catálogo |
| `pruebas` | CRUD total | Lee catálogo | Lee catálogo | Lee catálogo |
| `indicadores_logro` | CRUD total | Lee catálogo | Lee catálogo | Lee catálogo |
| `clan_actividades` | CRUD total | Lee catálogo | Lee catálogo | Lee catálogo |
| `clan_actividades_personales` | Lee todas | Lee las de su unidad | Lee las de su equipo | CRUD de las propias |
| `logros_joven` | Lee todos | Lee los de su unidad | Lee los de su equipo | CRUD de los propios |
| `evidencias` | Lee todas | Lee las de su unidad | Lee las de su equipo | CRUD de las propias y lee las compartidas con él |
| `evidencia_participantes` | Lee todas | Lee las de su unidad | Lee las de su equipo | Lee las suyas y gestiona las de sus evidencias |
| `admin_audit_log` | Lee | Sin acceso | Sin acceso | Sin acceso |

Notas:

- El admin lee evidencias y logros de todas las unidades, pero no los crea, edita ni elimina.
- El adulto y el líder no pueden crear, editar ni eliminar evidencias ajenas.
- Un joven no puede crear evidencias para otro joven.
- Un joven etiquetado puede leer una evidencia compartida, pero no editarla ni eliminarla.
- Staff queda fuera de la RLS de adultos y líderes.
- La protección de columnas de `profiles` se hace con trigger, no solo con RLS.
- El auto-registro usa `unidades_registro()` para listar unidades/equipos sin exponer miembros.

## 6. Storage

### Bucket `evidencias-media`

- Privado.
- Ruta: `{joven_id}/{evidencia_id}.{ext}`.
- El joven puede insertar, leer, actualizar y borrar sus propios objetos.
- El adulto puede leer objetos de jóvenes de su unidad.
- El líder puede leer objetos de jóvenes de su equipo.
- El admin puede leer todos los objetos de evidencias, sin escribir.
- Un joven etiquetado en una evidencia compartida puede leer sus archivos.
- Staff queda fuera del alcance de adultos y líderes.
- Las URLs se generan firmadas desde la app y el backoffice.

### Bucket `avatars`

- Público de lectura.
- Ruta: `{user_id}/avatar.{ext}`.
- Solo el dueño puede escribir.
- Se usa para fotos de perfil.

## 7. Seed

Archivos:

- `supabase/migrations/0002_seed_tropa.sql`: etapas, grupos y requisitos de Tropa.
- `scripts/seed_demo_users.py`: usuarios demo con `service_role`.

Los seeds de catálogo son idempotentes. Incluyen Tropa, Manada, Comunidad y Clan, además de los indicadores de logro.

### Usuarios demo

| Rol | Email | Contraseña |
|---|---|---|
| Joven Tropa (guía) | `joven.tropa@bitacora.dev` | `Bitacora123!` |
| Joven Manada | `joven.manada@bitacora.dev` | `Bitacora123!` |
| Joven Clan | `joven.clan@bitacora.dev` | `Bitacora123!` |
| Adulto Tropa | `adulto@bitacora.dev` | `Bitacora123!` |
| Adulto Clan | `adulto.clan@bitacora.dev` | `Bitacora123!` |
| Admin | `admin@bitacora.dev` | `Bitacora123!` |

El script crea el usuario en Auth y actualiza su perfil. Requiere `SUPABASE_SERVICE_ROLE_KEY` en `.env`, nunca en Flutter.

## 8. Migraciones

```text
supabase/
├── migrations/
│   ├── 0001_initial_schema.sql
│   ├── ...
│   ├── 0011_admin_audit.sql
│   ├── 0012_adulto_gestion_jovenes.sql
│   ├── 0013_catalogo_delete_guards.sql
│   ├── 0014_self_signup_rama.sql
│   ├── 0015_admin_evidencias.sql
│   ├── 0016_indicadores_logro.sql
│   ├── 0017_seed_indicadores_logro.sql
│   ├── 0018_comunidad_etapas.sql
│   ├── 0019_seed_comunidad_logros.sql
│   ├── 0020_unidades_equipos.sql
│   ├── 0021_self_signup_unidad.sql
│   ├── 0022_fechas_metas.sql
│   ├── 0023_evidencias_compartidas.sql
│   └── 0024_indicadores_por_unidad.sql
└── tests/
    └── 0001_rls.test.sql
```

Flujo recomendado en este entorno:

```powershell
.\scripts\apply_supabase.ps1
```

Ese script usa `scripts/apply_supabase_api.py`, que aplica el esquema y el seed por la Management API de Supabase. No necesita conexión directa a PostgreSQL.

Flujo alternativo con CLI:

```powershell
supabase link --project-ref <ref>
supabase db push
supabase test db
```

En esta red el puerto 5432 está bloqueado, por eso el flujo principal usa la Management API. El DDL completo y las políticas están en `supabase/migrations/0001_initial_schema.sql`.
