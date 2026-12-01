# 02 — Base de datos y RLS

## 1. Diagrama entidad-relación

```mermaid
erDiagram
    auth_users ||--|| profiles : "1 a 1"
    subgrupos ||--o{ profiles : "agrupa"
    etapas ||--o{ pruebas : "contiene"
    pruebas ||--o{ evidencias : "se evidencia"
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
        text media_path
        tipo_media media_tipo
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

### `subgrupos`

| Columna | Tipo | Regla |
|---|---|---|
| `id` | uuid | PK |
| `nombre` | text | no vacío |
| `tipo` | tipo_subgrupo | `patrulla` o `equipo` |
| `rama` | rama_scout | `tropa` o `comunidad` según el tipo |
| `created_at` | timestamptz | default now() |
| `updated_at` | timestamptz | trigger |

Restricciones:

- `patrulla` solo existe en `tropa`.
- `equipo` solo existe en `comunidad`.
- `unique (rama, tipo, nombre)`.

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
| `rama` | rama_scout | null para admin; obligatoria para adulto |
| `subgrupo_id` | uuid | FK a `subgrupos`, solo jóvenes de Tropa o Comunidad |
| `activo` | boolean | default `false` |
| `created_at` / `updated_at` | timestamptz | auditoría |

Reglas:

- Admin: `rama = null`, `subgrupo_id = null`.
- Adulto: `rama` obligatoria, `subgrupo_id = null`.
- Joven: `rama` puede ser null mientras la cuenta está pendiente.
- Joven de Manada o Clan: `subgrupo_id = null`.
- Joven de Tropa: `subgrupo_id` debe ser una patrulla.
- Joven de Comunidad: `subgrupo_id` debe ser un equipo.
- Un joven de Tropa o Comunidad puede tener `subgrupo_id = null` mientras se le asigna.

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
| `created_at` / `updated_at` | timestamptz | auditoría |

Comunidad no puede tener etapas: lo impide el CHECK `etapas_solo_catalogo_check`.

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

### `evidencias`

| Columna | Tipo | Regla |
|---|---|---|
| `id` | uuid | PK |
| `joven_id` | uuid | FK a `profiles`, cascade |
| `prueba_id` | uuid | FK a `pruebas`, cascade |
| `media_path` | text | ruta en Storage |
| `media_tipo` | tipo_media | `foto` o `video` |
| `descripcion` | text | obligatoria |
| `created_at` / `updated_at` | timestamptz | auditoría |

Restricciones:

- No hay restricción única por `(joven_id, prueba_id)`: una prueba puede tener **varias evidencias**.
- Cada fila representa un archivo (foto o video).
- No hay columna de estado: la existencia de al menos una fila significa que la prueba está cumplida.
- Índice no único `(joven_id, prueba_id)` para acelerar la galería.

## 4. Funciones y triggers

### Funciones auxiliares

| Función | Retorna | Uso |
|---|---|---|
| `current_rol()` | rol_usuario | Rol del usuario autenticado |
| `current_rama()` | rama_scout | Rama del usuario autenticado |
| `is_admin()` | boolean | Atajo de rol |
| `is_adulto()` | boolean | Atajo de rol |
| `is_joven()` | boolean | Atajo de rol |
| `puede_ver_evidencia(uuid)` | boolean | Autor o adulto de la misma rama |
| `prueba_pertenece_a_rama(uuid, rama_scout)` | boolean | Validación de catálogo |

Todas son `security definer` y `stable` para evitar recursión de RLS.

### Triggers

| Trigger | Tabla | Acción |
|---|---|---|
| `on_auth_user_created` | `auth.users` | Crea el perfil al registrarse |
| `on_auth_user_email_updated` | `auth.users` | Sincroniza el email |
| `profiles_set_updated_at` | `profiles` | Actualiza `updated_at` |
| `profiles_validar_subgrupo` | `profiles` | Valida patrulla/equipo |
| `profiles_proteger_campos` | `profiles` | Protege rol, rama, subgrupo, activo y email |
| `subgrupos_set_updated_at` | `subgrupos` | Actualiza `updated_at` |
| `etapas_set_updated_at` | `etapas` | Actualiza `updated_at` |
| `pruebas_set_updated_at` | `pruebas` | Actualiza `updated_at` |
| `evidencias_set_updated_at` | `evidencias` | Actualiza `updated_at` |
| `evidencias_validar` | `evidencias` | Valida joven activo, rama y prueba |

## 5. Matriz RLS

| Tabla | Admin | Adulto | Joven |
|---|---|---|---|
| `subgrupos` | CRUD total | CRUD de su rama | Lee |
| `profiles` | CRUD total | Lee y edita datos básicos de su rama | Lee y edita sus datos básicos |
| `etapas` | CRUD total | Lee catálogo de su rama | Lee catálogo de su rama |
| `pruebas` | CRUD total | Lee catálogo de su rama | Lee catálogo de su rama |
| `evidencias` | Sin acceso | Lee evidencias de su rama | CRUD de sus propias evidencias |

Notas:

- El admin no navega evidencias.
- El adulto no puede crear, editar ni eliminar evidencias.
- Un joven no puede crear evidencias para otro joven.
- Un joven de Comunidad no puede leer etapas ni pruebas.
- La protección de columnas de `profiles` se hace con trigger, no solo con RLS.

## 6. Storage

### Bucket `evidencias-media`

- Privado.
- Ruta: `{joven_id}/{evidencia_id}.{ext}`.
- El joven puede insertar, leer, actualizar y borrar sus propios objetos.
- El adulto puede leer objetos de jóvenes de su rama.
- El admin no tiene acceso.
- Las URLs se generan firmadas desde la app.

### Bucket `avatars`

- Público de lectura.
- Ruta: `{user_id}/avatar.{ext}`.
- Solo el dueño puede escribir.
- Se usa para fotos de perfil.

## 7. Seed

Archivos:

- `supabase/migrations/0002_seed_tropa.sql`: etapas, grupos y requisitos de Tropa.
- `scripts/seed_demo_users.py`: usuarios demo con `service_role`.

El seed de catálogo es idempotente. Se siembra solo Tropa en esta iteración.

### Usuarios demo

| Rol | Email | Contraseña |
|---|---|---|
| Joven Tropa | `joven.tropa@bitacora.dev` | `Bitacora123!` |
| Adulto | `adulto@bitacora.dev` | `Bitacora123!` |
| Admin | `admin@bitacora.dev` | `Bitacora123!` |

El script crea el usuario en Auth y actualiza su perfil. Requiere `SUPABASE_SERVICE_ROLE_KEY` en `.env`, nunca en Flutter.

## 8. Migraciones

```text
supabase/
├── migrations/
│   ├── 0001_initial_schema.sql
│   └── 0002_seed_tropa.sql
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
