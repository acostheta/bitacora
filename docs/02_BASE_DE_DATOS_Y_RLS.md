# 02 — Base de datos y RLS

## 1. Diagrama entidad-relación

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

Comunidad tiene 4 etapas (Peregrino, Precursor, Viajero y Caminante Visionario) y trabaja con indicadores de logro; no tiene pruebas de Adelanto.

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
| `profiles_proteger_campos` | `profiles` | Protege rol, rama y email. El adulto puede cambiar subgrupo y activo de jóvenes de su rama |
| `subgrupos_set_updated_at` | `subgrupos` | Actualiza `updated_at` |
| `etapas_set_updated_at` | `etapas` | Actualiza `updated_at` |
| `pruebas_set_updated_at` | `pruebas` | Actualiza `updated_at` |
| `evidencias_set_updated_at` | `evidencias` | Actualiza `updated_at` |
| `evidencias_validar` | `evidencias` | Valida joven activo, rama, prueba o actividad de Clan |
| `clan_personales_set_updated_at` | `clan_actividades_personales` | Actualiza `updated_at` |
| `clan_personales_validar` | `clan_actividades_personales` | Valida joven de Clan, etapa y autoría |

## 5. Matriz RLS

| Tabla | Admin | Adulto | Joven |
|---|---|---|---|
| `subgrupos` | CRUD total | CRUD de su rama | Lee |
| `profiles` | CRUD total | Lee y edita datos básicos de su rama | Lee y edita sus datos básicos |
| `etapas` | CRUD total | Lee catálogo de su rama | Lee catálogo de su rama |
| `pruebas` | CRUD total | Lee catálogo de su rama | Lee catálogo de su rama |
| `clan_actividades` | CRUD total | Lee catálogo | Lee catálogo |
| `clan_actividades_personales` | Lee todas | Lee las de su rama | CRUD de las propias |
| `evidencias` | Lee todas | Lee evidencias de su rama | CRUD de sus propias evidencias |
| `admin_audit_log` | Lee | Sin acceso | Sin acceso |

Notas:

- El admin lee evidencias de todas las ramas, pero no las crea, edita ni elimina.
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
- El admin puede leer todos los objetos de evidencias, sin escribir.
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

Los seeds de catálogo son idempotentes. Incluyen Tropa, Manada y Clan.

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
│   ├── ...
│   ├── 0011_admin_audit.sql
│   ├── 0012_adulto_gestion_jovenes.sql
│   ├── 0013_catalogo_delete_guards.sql
│   ├── 0014_self_signup_rama.sql
│   └── 0015_admin_evidencias.sql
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
