-- Bitácora — Aplicar todo el esquema y los seeds
-- Pegar completo en Supabase Dashboard > SQL Editor > Run.
-- Generado desde 0001 a 0022.

-- ===== 0001_initial_schema.sql =====
-- Bitácora — Esquema inicial
-- Sprint 1: perfiles, subgrupos, catálogo de Tropa y evidencias.
-- No incluye posts ni feed social (Fase 2 diferida).

begin;

-- ============================================================
-- 1. Extensiones y tipos
-- ============================================================

create extension if not exists pgcrypto;

create type public.rol_usuario as enum ('admin', 'adulto', 'joven');
create type public.rama_scout as enum ('manada', 'tropa', 'comunidad', 'clan');
create type public.tipo_subgrupo as enum ('patrulla', 'equipo');
create type public.tipo_prueba as enum ('basico', 'opcional');
create type public.tipo_media as enum ('foto', 'video');

-- ============================================================
-- 2. Tablas
-- ============================================================

create table public.subgrupos (
  id uuid primary key default gen_random_uuid(),
  nombre text not null check (length(btrim(nombre)) > 0),
  tipo public.tipo_subgrupo not null,
  rama public.rama_scout not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint subgrupos_tipo_rama_check check (
    (tipo = 'patrulla' and rama = 'tropa')
    or (tipo = 'equipo' and rama = 'comunidad')
  ),
  constraint subgrupos_rama_tipo_nombre_unique unique (rama, tipo, nombre)
);

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  nombres text not null check (length(btrim(nombres)) > 0),
  apellidos text not null default '',
  email text not null check (email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  fecha_nacimiento date,
  avatar_url text,
  rol public.rol_usuario not null default 'joven',
  rama public.rama_scout,
  subgrupo_id uuid references public.subgrupos (id) on delete set null,
  activo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profiles_rol_rama_check check (
    (rol = 'admin' and rama is null and subgrupo_id is null)
    or (rol = 'adulto' and rama is not null and subgrupo_id is null)
    or (
      rol = 'joven'
      and (
        (rama is null and subgrupo_id is null)
        or (rama in ('manada', 'clan') and subgrupo_id is null)
        or (rama in ('tropa', 'comunidad'))
      )
    )
  )
);

create unique index profiles_email_unique on public.profiles (lower(email));

create table public.etapas (
  id uuid primary key default gen_random_uuid(),
  rama public.rama_scout not null,
  codigo text not null check (length(btrim(codigo)) > 0),
  nombre text not null check (length(btrim(nombre)) > 0),
  descripcion text,
  orden integer not null check (orden > 0),
  es_maxima_insignia boolean not null default false,
  insignia_asset text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint etapas_solo_catalogo_check check (rama in ('manada', 'tropa', 'clan')),
  constraint etapas_rama_codigo_unique unique (rama, codigo),
  constraint etapas_rama_orden_unique unique (rama, orden)
);

create table public.pruebas (
  id uuid primary key default gen_random_uuid(),
  etapa_id uuid not null references public.etapas (id) on delete cascade,
  grupo text not null check (length(btrim(grupo)) > 0),
  nombre text not null check (length(btrim(nombre)) > 0),
  descripcion text not null check (length(btrim(descripcion)) > 0),
  tipo public.tipo_prueba not null,
  orden integer not null check (orden > 0),
  grupo_orden integer not null check (grupo_orden > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint pruebas_etapa_grupo_nombre_unique unique (etapa_id, grupo, nombre),
  constraint pruebas_etapa_orden_unique unique (etapa_id, orden)
);

create table public.evidencias (
  id uuid primary key default gen_random_uuid(),
  joven_id uuid not null references public.profiles (id) on delete cascade,
  prueba_id uuid not null references public.pruebas (id) on delete cascade,
  media_path text not null check (length(btrim(media_path)) > 0),
  media_tipo public.tipo_media not null,
  descripcion text not null check (length(btrim(descripcion)) > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint evidencias_joven_prueba_unique unique (joven_id, prueba_id)
);

-- ============================================================
-- 3. Índices
-- ============================================================

create index profiles_rol_idx on public.profiles (rol);
create index profiles_rama_idx on public.profiles (rama);
create index profiles_subgrupo_idx on public.profiles (subgrupo_id);
create index profiles_activo_idx on public.profiles (activo);

create index subgrupos_rama_tipo_idx on public.subgrupos (rama, tipo);

create index etapas_rama_orden_idx on public.etapas (rama, orden);

create index pruebas_etapa_grupo_orden_idx
  on public.pruebas (etapa_id, grupo_orden, orden);

create index evidencias_joven_idx on public.evidencias (joven_id);
create index evidencias_prueba_idx on public.evidencias (prueba_id);

-- ============================================================
-- 4. Funciones auxiliares
-- ============================================================

create or replace function public.current_rol()
returns public.rol_usuario
language sql
stable
security definer
set search_path = public, auth
as $$
  select p.rol
  from public.profiles p
  where p.id = auth.uid();
$$;

create or replace function public.current_rama()
returns public.rama_scout
language sql
stable
security definer
set search_path = public, auth
as $$
  select p.rama
  from public.profiles p
  where p.id = auth.uid();
$$;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(public.current_rol() = 'admin', false);
$$;

create or replace function public.is_adulto()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(public.current_rol() = 'adulto', false);
$$;

create or replace function public.is_joven()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(public.current_rol() = 'joven', false);
$$;

create or replace function public.puede_ver_evidencia(p_joven_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, auth
as $$
  select
    auth.uid() = p_joven_id
    or (
      public.current_rol() = 'adulto'
      and exists (
        select 1
        from public.profiles p
        where p.id = p_joven_id
          and p.rama = public.current_rama()
      )
    );
$$;

create or replace function public.prueba_pertenece_a_rama(
  p_prueba_id uuid,
  p_rama public.rama_scout
)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.pruebas pr
    join public.etapas e on e.id = pr.etapa_id
    where pr.id = p_prueba_id
      and e.rama = p_rama
  );
$$;

-- ============================================================
-- 5. Triggers
-- ============================================================

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_email text;
  v_nombres text;
  v_apellidos text;
begin
  v_email := lower(coalesce(new.email, new.id::text || '@pendiente.local'));
  v_nombres := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'nombres', '')), '');
  v_apellidos := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'apellidos', '')), '');

  insert into public.profiles (id, nombres, apellidos, email)
  values (
    new.id,
    coalesce(v_nombres, split_part(v_email, '@', 1)),
    coalesce(v_apellidos, ''),
    v_email
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

create or replace function public.handle_user_email_update()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.email is not null then
    update public.profiles
    set email = lower(new.email)
    where id = new.id;
  end if;
  return new;
end;
$$;

create or replace function public.validar_subgrupo_profile()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_tipo public.tipo_subgrupo;
  v_rama public.rama_scout;
begin
  if new.subgrupo_id is null then
    return new;
  end if;

  if new.rol <> 'joven' then
    raise exception 'Solo los jóvenes pueden tener subgrupo';
  end if;

  select s.tipo, s.rama
  into v_tipo, v_rama
  from public.subgrupos s
  where s.id = new.subgrupo_id;

  if not found then
    raise exception 'El subgrupo no existe';
  end if;

  if new.rama is null or v_rama <> new.rama then
    raise exception 'El subgrupo no pertenece a la rama del perfil';
  end if;

  if new.rama = 'tropa' and v_tipo <> 'patrulla' then
    raise exception 'Un joven de Tropa solo puede pertenecer a una patrulla';
  end if;

  if new.rama = 'comunidad' and v_tipo <> 'equipo' then
    raise exception 'Un joven de Comunidad solo puede pertenecer a un equipo';
  end if;

  if new.rama not in ('tropa', 'comunidad') then
    raise exception 'Esta rama no admite subgrupo';
  end if;

  return new;
end;
$$;

create or replace function public.proteger_campos_profile()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  -- Service role o procesos internos sin sesión pueden administrar todo.
  if auth.uid() is null or public.is_admin() then
    return new;
  end if;

  if old.rol is distinct from new.rol
     or old.rama is distinct from new.rama
     or old.subgrupo_id is distinct from new.subgrupo_id
     or old.activo is distinct from new.activo
     or old.email is distinct from new.email then
    raise exception 'No tienes permiso para modificar rol, rama, subgrupo, estado o email';
  end if;

  return new;
end;
$$;

create or replace function public.validar_evidencia()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_rol public.rol_usuario;
  v_rama public.rama_scout;
  v_activo boolean;
  v_etapa_rama public.rama_scout;
begin
  select p.rol, p.rama, p.activo
  into v_rol, v_rama, v_activo
  from public.profiles p
  where p.id = new.joven_id;

  if not found then
    raise exception 'El perfil del joven no existe';
  end if;

  if v_rol <> 'joven' then
    raise exception 'Solo los jóvenes pueden registrar evidencias';
  end if;

  if not v_activo then
    raise exception 'El perfil del joven está inactivo';
  end if;

  select e.rama
  into v_etapa_rama
  from public.pruebas pr
  join public.etapas e on e.id = pr.etapa_id
  where pr.id = new.prueba_id;

  if not found then
    raise exception 'La prueba no existe';
  end if;

  if v_etapa_rama not in ('manada', 'tropa', 'clan') then
    raise exception 'Esta rama no tiene Adelanto Progresivo';
  end if;

  if v_rama is null or v_rama <> v_etapa_rama then
    raise exception 'La prueba no pertenece a la rama del joven';
  end if;

  if auth.uid() is not null and auth.uid() <> new.joven_id then
    raise exception 'No puedes registrar evidencias para otro joven';
  end if;

  if tg_op = 'UPDATE' then
    if new.joven_id <> old.joven_id or new.prueba_id <> old.prueba_id then
      raise exception 'No se puede mover una evidencia a otro joven o prueba';
    end if;
  end if;

  return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

create trigger on_auth_user_email_updated
after update of email on auth.users
for each row execute function public.handle_user_email_update();

create trigger profiles_set_updated_at
before update on public.profiles
for each row execute function public.set_updated_at();

create trigger profiles_validar_subgrupo
before insert or update on public.profiles
for each row execute function public.validar_subgrupo_profile();

create trigger profiles_proteger_campos
before update on public.profiles
for each row execute function public.proteger_campos_profile();

create trigger subgrupos_set_updated_at
before update on public.subgrupos
for each row execute function public.set_updated_at();

create trigger etapas_set_updated_at
before update on public.etapas
for each row execute function public.set_updated_at();

create trigger pruebas_set_updated_at
before update on public.pruebas
for each row execute function public.set_updated_at();

create trigger evidencias_set_updated_at
before update on public.evidencias
for each row execute function public.set_updated_at();

create trigger evidencias_validar
before insert or update on public.evidencias
for each row execute function public.validar_evidencia();

-- ============================================================
-- 6. Row Level Security
-- ============================================================

alter table public.subgrupos enable row level security;
alter table public.profiles enable row level security;
alter table public.etapas enable row level security;
alter table public.pruebas enable row level security;
alter table public.evidencias enable row level security;

-- Subgrupos
create policy "subgrupos_select_authenticated"
on public.subgrupos for select
to authenticated
using (auth.uid() is not null);

create policy "subgrupos_admin_all"
on public.subgrupos for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

create policy "subgrupos_adulto_manage"
on public.subgrupos for all
to authenticated
using (public.is_adulto() and rama = public.current_rama())
with check (public.is_adulto() and rama = public.current_rama());

-- Perfiles
create policy "profiles_select_own_admin_adulto"
on public.profiles for select
to authenticated
using (
  id = auth.uid()
  or public.is_admin()
  or (public.is_adulto() and rama = public.current_rama())
);

create policy "profiles_insert_admin"
on public.profiles for insert
to authenticated
with check (public.is_admin());

create policy "profiles_update_own_admin_adulto"
on public.profiles for update
to authenticated
using (
  id = auth.uid()
  or public.is_admin()
  or (public.is_adulto() and rama = public.current_rama())
)
with check (
  id = auth.uid()
  or public.is_admin()
  or (public.is_adulto() and rama = public.current_rama())
);

create policy "profiles_delete_admin"
on public.profiles for delete
to authenticated
using (public.is_admin());

-- Etapas
create policy "etapas_select_catalog_ramas"
on public.etapas for select
to authenticated
using (
  public.is_admin()
  or public.current_rama() in ('manada', 'tropa', 'clan')
);

create policy "etapas_admin_write"
on public.etapas for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

-- Pruebas
create policy "pruebas_select_catalog_ramas"
on public.pruebas for select
to authenticated
using (
  public.is_admin()
  or public.current_rama() in ('manada', 'tropa', 'clan')
);

create policy "pruebas_admin_write"
on public.pruebas for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

-- Evidencias
create policy "evidencias_select_own_or_adulto"
on public.evidencias for select
to authenticated
using (public.puede_ver_evidencia(joven_id));

create policy "evidencias_insert_own"
on public.evidencias for insert
to authenticated
with check (
  joven_id = auth.uid()
  and public.is_joven()
);

create policy "evidencias_update_own"
on public.evidencias for update
to authenticated
using (joven_id = auth.uid())
with check (joven_id = auth.uid());

create policy "evidencias_delete_own"
on public.evidencias for delete
to authenticated
using (joven_id = auth.uid());

-- ============================================================
-- 7. Storage
-- ============================================================

insert into storage.buckets (id, name, public)
values
  ('evidencias-media', 'evidencias-media', false),
  ('avatars', 'avatars', true)
on conflict (id) do update set public = excluded.public;

-- Evidencias: el joven escribe en su propia carpeta.
create policy "evidencias_media_insert_own"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'evidencias-media'
  and public.is_joven()
  and (storage.foldername(name))[1] = auth.uid()::text
);

create policy "evidencias_media_select_own_or_adulto"
on storage.objects for select
to authenticated
using (
  bucket_id = 'evidencias-media'
  and (
    (storage.foldername(name))[1] = auth.uid()::text
    or (
      public.is_adulto()
      and exists (
        select 1
        from public.profiles p
        where p.id::text = (storage.foldername(name))[1]
          and p.rama = public.current_rama()
      )
    )
  )
);

create policy "evidencias_media_update_own"
on storage.objects for update
to authenticated
using (
  bucket_id = 'evidencias-media'
  and (storage.foldername(name))[1] = auth.uid()::text
)
with check (
  bucket_id = 'evidencias-media'
  and (storage.foldername(name))[1] = auth.uid()::text
);

create policy "evidencias_media_delete_own"
on storage.objects for delete
to authenticated
using (
  bucket_id = 'evidencias-media'
  and (storage.foldername(name))[1] = auth.uid()::text
);

-- Avatares: lectura pública, escritura solo del dueño.
create policy "avatars_select_all"
on storage.objects for select
using (bucket_id = 'avatars');

create policy "avatars_insert_own"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
);

create policy "avatars_update_own"
on storage.objects for update
to authenticated
using (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
)
with check (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
);

create policy "avatars_delete_own"
on storage.objects for delete
to authenticated
using (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
);

-- ============================================================
-- 8. Permisos
-- ============================================================

revoke all on public.subgrupos from anon;
revoke all on public.profiles from anon;
revoke all on public.etapas from anon;
revoke all on public.pruebas from anon;
revoke all on public.evidencias from anon;

grant usage on schema public to authenticated;
grant select, insert, update, delete
  on public.subgrupos, public.profiles, public.etapas, public.pruebas, public.evidencias
  to authenticated;
grant execute on all functions in schema public to authenticated;

-- ============================================================
-- 9. Comentarios
-- ============================================================

comment on table public.profiles is 'Perfil extendido de auth.users. Rol, rama y subgrupo son administrados por el admin.';
comment on table public.evidencias is 'Evidencia única por joven y prueba. Existencia = prueba cumplida.';
comment on table public.etapas is 'Etapas del Adelanto Básico. Solo Manada, Tropa y Clan.';
comment on table public.pruebas is 'Requisitos individuales agrupados por grupo temático.';

commit;

-- ===== 0002_seed_tropa.sql =====
-- Bitácora — Seed del catálogo de Tropa
-- Solo se siembra Tropa en esta iteración.
-- Es idempotente: se puede ejecutar varias veces.

begin;

insert into public.subgrupos (nombre, tipo, rama)
select 'Patrulla Águila', 'patrulla', 'tropa'
where not exists (
  select 1
  from public.subgrupos
  where nombre = 'Patrulla Águila'
    and rama = 'tropa'
);

-- Etapa: Aventurero
with etapa as (
  insert into public.etapas (rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset)
  values (
    'tropa',
    'tropa_aventurero',
    'Aventurero',
    'Etapa de vinculación a la Tropa. Duración estimada: 4 a 8 semanas.',
    1,
    false,
    'assets/insignias/tropa/aventurero.jpeg'
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden)
select
  etapa.id,
  v.grupo,
  v.nombre,
  v.descripcion,
  v.tipo::public.tipo_prueba,
  v.orden,
  v.grupo_orden
from etapa
cross join (values
  ('Pruebas de la etapa', 'Ley, Principios y Promesa', 'Verbalizar la Ley Scout, los Principios, las Virtudes, la Promesa, el Lema y la Oración Scout. En grupo de personas, indicar qué entiende por cada uno de estos valores.', 'basico', 1, 1),
  ('Pruebas de la etapa', 'Uniforme Scout', 'Describir cada una de las partes del uniforme Scout y la razón de ser de su inclusión. Verbalizar lo que se espera de él al ser portador del uniforme.', 'basico', 2, 1),
  ('Pruebas de la etapa', 'Firma y Tótem de Patrulla', 'Hacer la Firma Scout, poder identificar a otros a través del Tótem de Patrulla y conocer los otros componentes del Espíritu de Patrulla que aplicará.', 'basico', 3, 1),
  ('Pruebas de la etapa', 'Señales y rastro', 'Conocer las señales de pistas básicas y las reglas para su utilización; poder dejar y seguir un rastro de por lo menos 1 km.', 'basico', 4, 1),
  ('Pruebas de la etapa', 'Morral y excursión', 'Preparar su morral para realizar excursiones de larga caminata y participar en actividades de este tipo con la Patrulla o Tropa.', 'basico', 5, 1),
  ('Pruebas de la etapa', 'Flor de Lis', 'Conocer el significado de la Flor de Lis Mundial y la Nacional.', 'basico', 6, 1),
  ('Pruebas de la etapa', 'Saludos y señales', 'Conocer los saludos y señales de uso común en los Scouts, así como su significado.', 'basico', 7, 1),
  ('Pruebas de la etapa', 'Historia del Escultismo', 'Conocer la historia del Escultismo. Poder señalar acontecimientos importantes de ese proceso, tanto nacional como internacionalmente, y razonar la importancia de los mismos.', 'basico', 8, 1),
  ('Pruebas de la etapa', 'Solicitud de Promesa', 'Solicitar la celebración de su Promesa a su Patrulla.', 'basico', 9, 1)
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  orden = excluded.orden,
  grupo_orden = excluded.grupo_orden;

-- Etapa: Explorador
with etapa as (
  insert into public.etapas (rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset)
  values (
    'tropa',
    'tropa_explorador',
    'Explorador',
    'Etapa de adquisición de técnicas y herramientas para explorar la vida al aire libre. Duración estimada: 2 años.',
    2,
    false,
    'assets/insignias/tropa/explorador.jpeg'
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden)
select
  etapa.id,
  v.grupo,
  v.nombre,
  v.descripcion,
  v.tipo::public.tipo_prueba,
  v.orden,
  v.grupo_orden
from etapa
cross join (values
  ('Nudos y Amarres', 'Nudos básicos', 'Realizar y conocer la aplicación de los siguientes nudos: Rizo Plano, Vuelta Escota, Leñador, Ballestrinque, As de Guía, Cote Doble, Amarre Diagonal, Amarre Cuadrado, Amarre en Ocho o Redondo.', 'basico', 1, 1),
  ('Nudos y Amarres', 'Rincón de Patrulla', 'Conocer y hacer las construcciones básicas de un rincón de Patrulla: cocina de altar, mesa con asientos, herramentero y leñero.', 'basico', 2, 1),
  ('Nudos y Amarres', 'Refugio de Patrulla', 'Diseño y elaboración de un refugio para toda la Patrulla.', 'opcional', 3, 1),
  ('Nudos y Amarres', 'Veinte astucias', 'Elaborar 20 astucias en campamento y demostrar su utilidad.', 'opcional', 4, 1),
  ('Nudos y Amarres', 'Asta de bandera', 'Durante un campamento, construir un asta para una bandera.', 'opcional', 5, 1),
  ('Fuego y Cocina', 'Leña y fogatas', 'Identificar, clasificar y conservar la leña para fogatas en los climas característicos de su región.', 'basico', 6, 2),
  ('Fuego y Cocina', 'Tipos de fuego', 'Hacer y mantener un fuego de pirámide, túnel y trampero.', 'basico', 7, 2),
  ('Fuego y Cocina', 'Terreno para fogatas', 'Limpiar y escoger el terreno para fogatas.', 'basico', 8, 2),
  ('Fuego y Cocina', 'Prevención de incendios', 'Conocer las técnicas para prevenir incendios.', 'basico', 9, 2),
  ('Fuego y Cocina', 'Apagar una fogata', 'Apagar correctamente una fogata.', 'basico', 10, 2),
  ('Fuego y Cocina', 'Comidas básicas', 'Preparar comidas básicas en campamento como: pasta, arroz, carne, perico, plátanos, sopa y vegetales.', 'basico', 11, 2),
  ('Fuego y Cocina', 'Menú balanceado', 'Elaborar un menú balanceado para un campamento mínimo de tres días.', 'opcional', 12, 2),
  ('Fuego y Cocina', 'Implementos de cocina', 'Elaborar con recursos de la naturaleza implementos de cocina tales como platos, vasos y cubiertos.', 'opcional', 13, 2),
  ('Equipo y Herramienta', 'Terreno y carpa', 'Escoger adecuadamente y limpiar el terreno para instalar una carpa.', 'basico', 14, 3),
  ('Equipo y Herramienta', 'Seguridad con herramientas', 'Conocer las reglas de seguridad para el manejo de herramientas (navaja, cuchillo, machete, tronzador, hachuela, pico, chicora) y mantenerlas en buen estado.', 'basico', 15, 3),
  ('Equipo y Herramienta', 'Equipo de Patrulla', 'Administrar y mantener el equipo de Patrulla convenientemente, garantizando su uso apropiado.', 'basico', 16, 3),
  ('Equipo y Herramienta', 'Cajón o talega', 'Construir un cajón o talega de Patrulla.', 'opcional', 17, 3),
  ('Equipo y Herramienta', 'Impermeabilizar toldo', 'Saber impermeabilizar un toldo.', 'opcional', 18, 3),
  ('Orientación y Exploración', 'Rosa de los vientos', 'Identificar los puntos cardinales, laterales y colaterales de la rosa de los vientos.', 'basico', 19, 4),
  ('Orientación y Exploración', 'Brújula', 'Orientarse utilizando la brújula.', 'basico', 20, 4),
  ('Orientación y Exploración', 'Planos y mapas', 'Leer planos y mapas geopolíticos.', 'basico', 21, 4),
  ('Orientación y Exploración', 'Libreta y croquis', 'Preparar una libreta de campo siguiendo una ruta y preparar el croquis de ruta.', 'basico', 22, 4),
  ('Orientación y Exploración', 'Excursión con pernocta', 'Preparar una excursión con pernocta donde participe su Patrulla. Elaborar la libreta de campo, el mapa de la ruta seguida y el croquis del área en que acampó.', 'basico', 23, 4),
  ('Orientación y Exploración', 'Norte por constelaciones', 'Ubicar el Norte guiándose por las constelaciones (al menos dos).', 'basico', 24, 4),
  ('Orientación y Exploración', 'Cálculo de áreas', 'Calcular áreas, alturas y distancias utilizando métodos de estimación.', 'basico', 25, 4),
  ('Orientación y Exploración', 'Constelaciones', 'Conocer por lo menos diez (10) constelaciones visibles desde su región.', 'opcional', 26, 4),
  ('Orientación y Exploración', 'Mapa estelar', 'Saber leer y utilizar un mapa estelar, ubicando las constelaciones antes descritas.', 'opcional', 27, 4),
  ('Orientación y Exploración', 'Períodos de constelaciones', 'Conocer los períodos en que se observan las constelaciones antes mencionadas y las razones de ello.', 'opcional', 28, 4),
  ('Primeros Auxilios', 'Botiquín de Patrulla', 'Dotar y mantener un equipo completo de primeros auxilios de Patrulla.', 'basico', 29, 5),
  ('Primeros Auxilios', 'Signos vitales', 'Conocer cómo se hace y tomar los signos vitales (frecuencia respiratoria, tensión arterial, temperatura, reflejo pupilar y pulso), considerando los valores normales y qué hacer en caso de shock.', 'basico', 30, 5),
  ('Primeros Auxilios', 'Heridas y quemaduras', 'Saber qué hacer en caso de excoriaciones, heridas, quemaduras y picaduras de insectos.', 'basico', 31, 5),
  ('Primeros Auxilios', 'Vendajes', 'Saber hacer los siguientes vendajes y demostrar su uso: mano, pie, rodilla, cabestrillo, cabeza y clavícula.', 'basico', 32, 5),
  ('Primeros Auxilios', 'Camillas', 'Identificar y realizar diferentes tipos de camillas para el traslado de heridos.', 'basico', 33, 5),
  ('Primeros Auxilios', 'Asistencia psicológica', 'Saber prestar asistencia psicológica en caso de emergencias.', 'opcional', 34, 5),
  ('Comunicaciones', 'Semáforo', 'Conocer el abecedario y los signos convencionales en semáforo. Transmitir y recibir por lo menos ocho palabras por minuto.', 'basico', 35, 6),
  ('Comunicaciones', 'Banderolas', 'Preparar un juego de banderolas de acuerdo con las normas internacionales.', 'basico', 36, 6),
  ('Comunicaciones', 'Cadena de comunicación', 'Integrarse y mantener la cadena de comunicación (que puede usarse en emergencias) para tu Tropa.', 'basico', 37, 6),
  ('Comunicaciones', 'Cadena comunitaria', 'Crear o participar en una cadena de comunicación (con la comunidad, edificio, instituciones, zona rural, etc.) en caso de emergencia, utilizando el mejor medio a su alcance (Internet, radioaficionados, telégrafo, zumbador u otro medio).', 'opcional', 38, 6),
  ('Comunicaciones', 'Visita a un medio', 'Visitar junto con tu Patrulla un medio de comunicación de la comunidad donde vives.', 'opcional', 39, 6),
  ('Comunicaciones', 'Claves y códigos', 'Crear claves y códigos secretos.', 'opcional', 40, 6),
  ('Seguridad', 'Accidentes en el hogar', 'Conocer las normas para prevenir accidentes en el hogar.', 'basico', 41, 7),
  ('Seguridad', 'Inventario de riesgos', 'Realizar un inventario en tu casa y en el local de grupo de los objetos o situaciones que puedan generar accidentes, e incentivar acciones para mejorarlos.', 'basico', 42, 7),
  ('Seguridad', 'Teléfonos de emergencia', 'Elaborar una lista con los datos personales y teléfonos de emergencia: policías, hospitales, bomberos, G.N., centros asistenciales, grupos de rescate, etc.', 'basico', 43, 7),
  ('Seguridad', 'Emergencias y desastres', 'Saber qué hacer en caso de corto circuito, incendios, fugas de gas y desastres naturales frecuentes en tu zona.', 'basico', 44, 7),
  ('Seguridad', 'Inventario comunitario', 'Realizar un inventario en tu comunidad, edificio o colegio de los objetos o situaciones que pueden generar accidentes, e incentivar acciones para mejorarlo.', 'opcional', 45, 7),
  ('Espiritualidad', 'Ley y Promesa diaria', 'Practicar la Ley y la Promesa Scout en tu vida diaria.', 'basico', 46, 8),
  ('Espiritualidad', 'Servicio de un día', 'Participar en un servicio de un día que puede ser en tu colegio, comunidad o local de grupo.', 'basico', 47, 8),
  ('Espiritualidad', 'Buena acción diaria', 'Practicar la buena acción diaria.', 'basico', 48, 8),
  ('Espiritualidad', 'Ceremonias religiosas', 'Participar activamente en las ceremonias o celebraciones de la religión a la que perteneces.', 'opcional', 49, 8)
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  orden = excluded.orden,
  grupo_orden = excluded.grupo_orden;

-- Etapa: Pionero
with etapa as (
  insert into public.etapas (rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset)
  values (
    'tropa',
    'tropa_pionero',
    'Pionero',
    'Etapa de dominio de técnicas, liderazgo y toma de decisiones. Duración estimada: 16 meses.',
    3,
    false,
    'assets/insignias/tropa/pionero.jpeg'
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden)
select
  etapa.id,
  v.grupo,
  v.nombre,
  v.descripcion,
  v.tipo::public.tipo_prueba,
  v.orden,
  v.grupo_orden
from etapa
cross join (values
  ('Nudos y Amarres', 'Nudos avanzados', 'Realizar los siguientes nudos y conocer su aplicación: Presilla de alondra, Fugitivo, Pescador, Margarita, Arrastre, Cosechero, Silla de bombero, Eslinga de andamio y de barril, refuerzo de cabo.', 'basico', 1, 1),
  ('Nudos y Amarres', 'Construcciones', 'Diseñar y elaborar alguna de las siguientes construcciones: torre de observación (mínimo cuatro metros), puente mono (mínimo ocho metros), puente vara (mínimo diez metros), teleférico (con caída mínima de 15 metros), cabaña en un árbol o balsa para toda la Patrulla.', 'opcional', 2, 1),
  ('Fuego y Cocina', 'Fuegos avanzados', 'Elaborar fuego de Polinesio, Consejo y Reflector.', 'basico', 3, 2),
  ('Fuego y Cocina', 'Platos primitivos', 'Preparar alguno de estos platos de comida primitiva: pan de cazador, kabob, arroz al bambú, papa o plátano asado, carne a la piedra, carne a la naranja u otros.', 'basico', 4, 2),
  ('Fuego y Cocina', 'Horno de campamento', 'Preparar una comida en campamento en un horno hecho por ti.', 'basico', 5, 2),
  ('Fuego y Cocina', 'Carbón', 'Elaborar carbón.', 'opcional', 6, 2),
  ('Fuego y Cocina', 'Curso de cocina', 'Participar en un curso de cocina.', 'opcional', 7, 2),
  ('Fuego y Cocina', 'Comida regional', 'Preparar en campamento una comida completa típica de tu región.', 'opcional', 8, 2),
  ('Fuego y Cocina', 'Postres de campamento', 'Preparar en campamento alguno de los siguientes platos: pabellón con baranda, pasticho, torta, arroz con leche o albóndigas.', 'opcional', 9, 2),
  ('Equipo y Herramienta', 'Herramientas y equipos', 'Utilizar y mantener el hacha de leñador, poleas, chicoras, cuerdas, mecates, lámparas de gas, kerosene, gasolina o alcohol.', 'basico', 10, 3),
  ('Equipo y Herramienta', 'Reparación de equipo', 'Reparar algún equipo de tu Patrulla que esté en mal estado.', 'basico', 11, 3),
  ('Equipo y Herramienta', 'Confección de equipo', 'Realizar dos de las siguientes opciones: confeccionar una carpa, un morral, un toldo o un saco de dormir; u organizar una actividad con tu Patrulla para recoger fondos destinados a mejorar el equipo.', 'opcional', 12, 3),
  ('Comunicaciones', 'Semáforo 15 ppm', 'Transmitir y recibir quince palabras por minuto en semáforo.', 'basico', 13, 4),
  ('Comunicaciones', 'Morse 10 ppm', 'Conocer el abecedario y los signos convencionales para transmitir morse y estar en capacidad de transmitir y recibir 10 palabras por minuto.', 'basico', 14, 4),
  ('Comunicaciones', 'Aparato de morse', 'Construir un aparato de transmisión en morse.', 'basico', 15, 4),
  ('Comunicaciones', 'Comunicación alternativa', 'Conocer y poder comunicarse a través de una de estas opciones: Internet; radios de transmisión de 11, 2 o 40 metros; medios audiovisuales; sistema Braille; sistema de comunicación para sordomudos; escribir, leer y hablar otro idioma; o mantener correspondencia escrita constante con un Scout de otro país.', 'opcional', 16, 4),
  ('Seguridad', 'Exposición sobre drogas y SIDA', 'Organizar y realizar, con apoyo de alguna institución o un sinodal, una exposición sobre el uso indebido de drogas o sobre el SIDA, en tu grupo Scout, colegio o comunidad.', 'basico', 17, 5),
  ('Seguridad', 'Derechos de la niñez', 'Conocer «Los derechos de los niños, niñas y jóvenes» y poder verbalizarlos indicando su alcance.', 'basico', 18, 5),
  ('Seguridad', 'Propuestas inadecuadas', 'Discutir con tu Patrulla y algún adulto de tu confianza sobre cómo actuar en caso de propuestas inadecuadas por parte de otras personas.', 'basico', 19, 5),
  ('Seguridad', 'Campañas sociales', 'Participar en campañas dirigidas por alguna institución pública donde actúe en función de la causa social que, según su opinión, merezca su esfuerzo y trabajo.', 'opcional', 20, 5),
  ('Seguridad', 'Defensa personal', 'Dominar lo básico de alguna técnica de defensa personal.', 'opcional', 21, 5),
  ('Seguridad', 'Salvamento en playa', 'Realizar el programa de Salvamento en la playa.', 'opcional', 22, 5),
  ('Espiritualidad', 'Ley y Promesa diaria', 'Practicar la Ley y la Promesa Scout en tu vida diaria.', 'basico', 23, 6),
  ('Espiritualidad', 'Servicio de dos días', 'Planificar y participar en un servicio de dos días que puede ser en tu colegio, comunidad o local de grupo.', 'basico', 24, 6),
  ('Espiritualidad', 'Buena acción diaria', 'Practicar la buena acción.', 'basico', 25, 6),
  ('Espiritualidad', 'Discusión de Promesa y Ley', 'Preparar una discusión de Promesa y Ley con tu Patrulla; puedes invitar a otras personas que puedan aportar a la discusión (Scout o no).', 'opcional', 26, 6),
  ('Orientación y Exploración', 'Orientación natural', 'Poder orientarse por medios naturales.', 'basico', 27, 7),
  ('Orientación y Exploración', 'Mapas topográficos', 'Interpretar un mapa con curvas de nivel, distancias y signos topográficos.', 'basico', 28, 7),
  ('Orientación y Exploración', 'Excursión con pernocta', 'Preparar y realizar, junto con otra persona (preferentemente otro Scout), una excursión con pernocta asesorado por tu Jefe de Tropa, tomando las medidas de seguridad apropiadas que garanticen tu integridad personal. Exponer los resultados a tu Patrulla o Tropa.', 'basico', 29, 7),
  ('Orientación y Exploración', 'Actividades de aventura', 'Practicar alguna de las siguientes actividades: escalada en roca, montañismo, andinismo, submarinismo, canotaje, espeleología, manejo de embarcaciones fluviales y marítimas, o deportes de playa (surf, windsurf, bodyboard, skimboard).', 'opcional', 30, 7),
  ('Orientación y Exploración', 'Cursos de naturaleza', 'Realizar uno de los siguientes cursos: ofidiología, ornitología, zoología, botánica, rapel o cocina de campamento.', 'opcional', 31, 7),
  ('Primeros Auxilios', 'Fracturas', 'Identificar los diferentes tipos de fracturas y saber qué hacer en cada caso.', 'basico', 32, 8),
  ('Primeros Auxilios', 'Traslado de heridos', 'Conocer los diferentes métodos para el traslado de heridos.', 'basico', 33, 8),
  ('Primeros Auxilios', 'Mordeduras', 'Saber socorrer a una persona con mordedura de serpiente o de animales rabiosos.', 'basico', 34, 8),
  ('Primeros Auxilios', 'Picaduras ponzoñosas', 'Saber tratar picaduras de animales ponzoñosos.', 'basico', 35, 8),
  ('Primeros Auxilios', 'Asfixia y respiración', 'Conocer las técnicas para atender los casos de asfixia mecánica y saber aplicar respiración boca a boca.', 'basico', 36, 8),
  ('Primeros Auxilios', 'Epilepsia y corazón', 'Saber cómo actuar en caso de ataque de epilepsia, ataque al corazón y crisis nerviosa.', 'basico', 37, 8),
  ('Primeros Auxilios', 'Cursos de primeros auxilios', 'Realizar los siguientes cursos dictados por instituciones especializadas: primeros auxilios y rescate y salvamento.', 'opcional', 38, 8)
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  orden = excluded.orden,
  grupo_orden = excluded.grupo_orden;

commit;

-- ===== 0003_seed_scout_bolivar.sql =====
-- Bitácora — Scout de Bolívar (máxima insignia de Tropa)
-- Agrega la cuarta etapa del recorrido de Tropa.
-- Es idempotente.

begin;

alter table public.pruebas
  add column if not exists grupo_minimo integer not null default 0;

alter table public.pruebas
  drop constraint if exists pruebas_grupo_minimo_check;

alter table public.pruebas
  add constraint pruebas_grupo_minimo_check check (grupo_minimo >= 0);

comment on column public.pruebas.grupo_minimo is
  'Cantidad mínima de requisitos a completar en el grupo. 0 = todos los básicos.';

with etapa as (
  insert into public.etapas (
    rama,
    codigo,
    nombre,
    descripcion,
    orden,
    es_maxima_insignia,
    insignia_asset
  )
  values (
    'tropa',
    'tropa_scout_bolivar',
    'Scout de Bolívar',
    'Máxima insignia de Tropa. Duración estimada: 6 meses.',
    4,
    true,
    'assets/insignias/tropa/scout_bolivar.jpeg'
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (
  etapa_id,
  grupo,
  nombre,
  descripcion,
  tipo,
  orden,
  grupo_orden,
  grupo_minimo
)
select
  etapa.id,
  v.grupo,
  v.nombre,
  v.descripcion,
  v.tipo::public.tipo_prueba,
  v.orden,
  v.grupo_orden,
  v.grupo_minimo
from etapa
cross join (values
  (
    'Proyecto de Vida',
    'Proyecto realista',
    'Diseñar un proyecto realista, establecer las metas y las acciones a realizar para cumplirlo, así como los mecanismos que permitirán saber si se cumplieron los objetivos.',
    'basico', 1, 1, 0
  ),
  (
    'Proyecto de Vida',
    'Papel en la comunidad',
    'Desempeñar un papel específico dentro de su comunidad que contribuya al mejoramiento del entorno (Centro de Estudiantes, sociedad bolivariana, agrupación religiosa, etc.).',
    'basico', 2, 1, 0
  ),
  (
    'Proyecto de Vida',
    'Espiritualidad',
    'Fortalecer su espiritualidad a través de la concienciación de los valores de la religión que practica y de la participación activa en la misma.',
    'basico', 3, 1, 0
  ),
  (
    'Proyecto de Vida',
    'Proyecto de vida a dos años',
    'Elaborar un proyecto de vida a dos años basado en sus intereses, habilidades y aspiraciones.',
    'basico', 4, 1, 0
  ),
  (
    'Desarrollo Personal',
    'Cartelera cultural',
    'Elaborar una cartelera exponiendo la importancia de la riqueza de la cultura popular de su región, producto de sus vivencias personales y sus investigaciones de campo.',
    'opcional', 5, 2, 2
  ),
  (
    'Desarrollo Personal',
    'Demostración de oficio',
    'Realizar una demostración del oficio que practique, elaborando algún elemento útil para su casa, escuela o grupo Scout, y enseñarle alguna técnica a alguien (soldadura, carpintería, electricidad, ebanistería, floristería, bordado, costura, tejido, macramé, electrónica, peluquería, plomería, etc.).',
    'opcional', 6, 2, 2
  ),
  (
    'Desarrollo Personal',
    'Actividad artística',
    'Planificar y participar en alguna actividad artística tal como pintura, escultura, teatro u otra de su escogencia.',
    'opcional', 7, 2, 2
  ),
  (
    'Desarrollo Personal',
    'Artículo publicado',
    'Escribir un artículo sobre un tema de su interés y lograr su publicación o divulgación en algún medio de comunicación local (periódico, revista, radio, televisión, folleto, etc.).',
    'opcional', 8, 2, 2
  ),
  (
    'Desarrollo Personal',
    'Visita guiada',
    'Diseñar y realizar una visita guiada para su Patrulla o grupo de amigos a un sitio de interés para ellos.',
    'opcional', 9, 2, 2
  ),
  (
    'Desarrollo Personal',
    'Exhibición o deporte',
    'Invitar a su Patrulla a una exhibición o a practicar el deporte de su preferencia.',
    'opcional', 10, 2, 2
  ),
  (
    'Desafío Scout',
    'Campamento con caminata o exploración',
    'Programar y participar con su Patrulla en un campamento Scout que tenga una de estas características: duración de tres días con una caminata; duración de tres días con una excursión; o duración de cuatro días y dos exploraciones.',
    'opcional', 11, 3, 2
  ),
  (
    'Desafío Scout',
    'Exploración de interés',
    'Programar y participar con su Patrulla en una exploración a un sitio de interés.',
    'opcional', 12, 3, 2
  ),
  (
    'Desafío Scout',
    'Feria o festival',
    'Organizar una feria o festival en un campamento Scout, en su iglesia o en su escuela.',
    'opcional', 13, 3, 2
  ),
  (
    'Desafío Scout',
    'Recaudación de fondos',
    'Programar y ejecutar una actividad en la cual recaude fondos para su Patrulla.',
    'opcional', 14, 3, 2
  ),
  (
    'Desafío Scout',
    'Excursión de 48 horas',
    'Realizar con otra persona una excursión de 48 horas donde queden demostradas sus capacidades físicas e intelectuales.',
    'opcional', 15, 3, 2
  ),
  (
    'Acción Social',
    'Plan de acción comunitario',
    'Investigar las necesidades de su comunidad y elaborar un plan de acción que ayude a resolver alguna de ellas; presentarlo y ejecutarlo junto a su Patrulla y/o un grupo de vecinos de su comunidad.',
    'opcional', 16, 4, 2
  ),
  (
    'Acción Social',
    'Proyecto ecológico',
    'Elaborar un proyecto ecológico que pueda realizar con su Patrulla y/o un grupo de vecinos, y llevarlo a cabo.',
    'opcional', 17, 4, 2
  ),
  (
    'Acción Social',
    'Organismos y leyes',
    'Investigar sobre los principales organismos que velan por el cumplimiento de las leyes en su Municipio o Parroquia (Alcaldía, Policías Municipales, Tránsito Terrestre, Consejo Municipal u otros). De acuerdo con los resultados, diseñar una actividad orientada a mejorar el cumplimiento de una ley específica y ejecutarla junto a su Patrulla y/o un grupo de vecinos.',
    'opcional', 18, 4, 2
  ),
  (
    'Acción Social',
    'Proyecto de largo alcance',
    'Intervenir en algún proyecto de largo alcance que implique trabajo desde el comienzo de la etapa, tal como Programa ACUDE, proyectos UNICEF, campañas de vacunación, campañas de prevención, etc.',
    'opcional', 19, 4, 2
  ),
  (
    'Acción Social',
    'Modelos políticos',
    'Investigar sobre los modelos políticos presentes en su comunidad, sus basamentos filosóficos y sus mecanismos de acción local.',
    'opcional', 20, 4, 2
  ),
  (
    'Acción Social',
    'Eventos de juventudes',
    'Participar en eventos o actividades de juventudes promovidos por otras instituciones.',
    'opcional', 21, 4, 2
  )
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  orden = excluded.orden,
  grupo_orden = excluded.grupo_orden,
  grupo_minimo = excluded.grupo_minimo;

commit;

-- ===== 0004_allow_multiple_evidencias.sql =====
-- Bitácora — Permitir varias evidencias por requisito
-- Cada fila de evidencias representa un archivo (foto o video).
-- Una prueba puede tener varias filas.

begin;

alter table public.evidencias
  drop constraint if exists evidencias_joven_prueba_unique;

create index if not exists evidencias_joven_prueba_idx
  on public.evidencias (joven_id, prueba_id);

commit;

-- ===== 0005_rename_pruebas_group.sql =====
-- Bitácora — Renombrar el grupo de Aventurero
-- De "Requisitos de la etapa" a "Pruebas de la etapa".

begin;

update public.pruebas
set grupo = 'Pruebas de la etapa'
where grupo = 'Requisitos de la etapa';

commit;

-- ===== 0006_seed_manada.sql =====
-- Bitácora — Seed del catálogo de Manada
-- 5 etapas del Adelanto Básico + Lobo Saltarín con desvinculación.
-- Es idempotente.

begin;

-- Etapa: Lobato o Lobezna
with etapa as (
  insert into public.etapas (rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset)
  values (
    'manada',
    'manada_lobato',
    'Lobato o Lobezna',
    'Etapa de vinculación a la Manada. Duración: 4 a 5 semanas.',
    1,
    false,
    null
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
select
  etapa.id,
  v.grupo,
  v.nombre,
  v.descripcion,
  v.tipo::public.tipo_prueba,
  v.orden,
  v.grupo_orden,
  v.grupo_minimo
from etapa
cross join (values
  ('Nombre y Domicilio', 'Sabe escribir y leer correctamente su nombre completo, domicilio y…', 'Sabe escribir y leer correctamente su nombre completo, domicilio y número telefónico (si tiene alguno).', 'basico', 1, 1, 0),
  ('Nombre y Domicilio', 'Sabe cómo ubicar a un familiar en caso de emergencia', 'Sabe cómo ubicar a un familiar en caso de emergencia (teléfono, dirección, etc.).', 'basico', 2, 1, 0),
  ('Lema y Saludo', 'Dice el lema y sabe su significado.', 'Dice el lema y sabe su significado.', 'basico', 3, 2, 0),
  ('Lema y Saludo', 'Realiza el saludo, sabe su significado y lo practica.', 'Realiza el saludo, sabe su significado y lo practica.', 'basico', 4, 2, 0),
  ('Oración', 'Recita de memoria la Oración de la Manada y entiende su significado.', 'Recita de memoria la Oración de la Manada y entiende su significado.', 'basico', 5, 3, 0),
  ('Ley', 'Verbaliza la Ley de la Manada', 'Verbaliza la Ley de la Manada. Dice lo que hará para cumplirla.', 'basico', 6, 4, 0),
  ('Máximas', 'Verbaliza las Máximas de la Manada', 'Verbaliza las Máximas de la Manada. Dice lo que hará para cumplirla.', 'basico', 7, 5, 0),
  ('Historia de Mowgli', 'Conoce el capítulo «Los Hermanos de Mowgli» del *Libro de las…', 'Conoce el capítulo «Los Hermanos de Mowgli» del *Libro de las Tierras Vírgenes* y reconoce los principales personajes con sus características resaltantes.', 'basico', 8, 6, 0),
  ('Mis Dirigentes', 'Conoce el nombre de sus dirigentes, su caracterización y sabe cómo…', 'Conoce el nombre de sus dirigentes, su caracterización y sabe cómo localizarlos.', 'basico', 9, 7, 0),
  ('Uniforme', 'Porta el Uniforme Scout según lo establece el reglamento y conoce…', 'Porta el Uniforme Scout según lo establece el reglamento y conoce las insignias de la Manada.', 'basico', 10, 8, 0),
  ('Tótem', 'Elabora su cinta de Tótem con su nombre, del color de su seisena,…', 'Elabora su cinta de Tótem con su nombre, del color de su seisena, para colocarla en el mismo al momento de su Promesa.', 'basico', 11, 9, 0),
  ('Promesa', 'Verbaliza la Promesa de la Manada y conoce su significado.', 'Verbaliza la Promesa de la Manada y conoce su significado.', 'basico', 12, 10, 0),
  ('Gran Aullido', 'Sabe hacer el Gran Aullido y conoce su significado.', 'Sabe hacer el Gran Aullido y conoce su significado.', 'basico', 13, 11, 0)
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  grupo_orden = excluded.grupo_orden,
  grupo_minimo = excluded.grupo_minimo;

-- Etapa: Huella Fresca
with etapa as (
  insert into public.etapas (rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset)
  values (
    'manada',
    'manada_huella_fresca',
    'Huella Fresca',
    'Primera huella del Lobato o Lobezna. Duración: 12 meses.',
    2,
    false,
    null
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
select
  etapa.id,
  v.grupo,
  v.nombre,
  v.descripcion,
  v.tipo::public.tipo_prueba,
  v.orden,
  v.grupo_orden,
  v.grupo_minimo
from etapa
cross join (values
  ('Raksha y Yo', 'Elabora un álbum donde describe con dibujos', 'Elabora un álbum donde describe con dibujos (usando lápiz, creyón, témpera, etc.) los cambios por los cuales ha pasado su cuerpo desde que nació hasta el momento.', 'basico', 1, 1, 0),
  ('Raksha y Yo', 'Demuestra a través de la práctica que conoce las reglas de higiene', 'Demuestra a través de la práctica que conoce las reglas de higiene: cepillarse los dientes, lavarse las manos antes de comer, bañarse diariamente, cambiarse de ropa interior.', 'basico', 2, 1, 0),
  ('Mang y los sentidos', 'Participa en por lo menos dos', 'Participa en por lo menos dos (2) juegos de cada uno de los cinco sentidos: vista, oído, olfato, gusto y tacto, distinguiendo correctamente dos de cada uno de estos estímulos.', 'basico', 3, 2, 0),
  ('Mi cubil', 'Llena una ficha con los siguientes datos', 'Llena una ficha con los siguientes datos: su lugar y fecha de nacimiento, nombre y dirección de sus padres.', 'basico', 4, 3, 0),
  ('Alrededor de mi cubil', 'Elabora un trabajo manual de los medios de transporte que conoce en', 'Elabora un trabajo manual de los medios de transporte que conoce en: plastilina, materiales de desecho, plegado de papel u otros.', 'basico', 5, 4, 0),
  ('Alrededor de mi cubil', 'Realiza un dibujo, pintura, collage, canción, relato o…', 'Realiza un dibujo, pintura, collage, canción, relato o representación de cómo divertirse cuidando el medio ambiente en cada una de las siguientes actividades:
Reuniones ordinarias.
Excursiones.
Acantonamientos.', 'basico', 6, 4, 0),
  ('Las Lecciones de Baloo', 'Representa mediante una dramatización cómo cumple con la Ley, las…', 'Representa mediante una dramatización cómo cumple con la Ley, las Máximas, la Promesa y la Buena Acción.', 'basico', 7, 5, 0),
  ('Las Lecciones de Baloo', 'Elabora una oración a su Dios.', 'Elabora una oración a su Dios.', 'basico', 8, 5, 0),
  ('Las Lecciones de Baloo', 'Realiza una Buena Acción diaria.', 'Realiza una Buena Acción diaria.', 'basico', 9, 5, 0),
  ('Entrenando con Bagheera', 'Rueda acostado por una ladera inclinada, un mínimo de 5 m, en…', 'Rueda acostado por una ladera inclinada, un mínimo de 5 m, en línea recta.', 'basico', 10, 6, 0),
  ('Entrenando con Bagheera', 'Hace la vuelta de carnero.', 'Hace la vuelta de carnero.', 'basico', 11, 6, 0),
  ('Entrenando con Bagheera', 'Participa en juegos de seguidillas tipo «Capitán Ordena» o «Simón…', 'Participa en juegos de seguidillas tipo «Capitán Ordena» o «Simón dice».', 'basico', 12, 6, 0),
  ('Entrenando con Bagheera', 'Utiliza uno o dos puntos de referencia diversos', 'Utiliza uno o dos puntos de referencia diversos (por dónde sale el sol, una montaña, una calle o avenida, un edificio, una casa, una urbanización, etc.) para ubicar su casa y su local de reunión.', 'basico', 13, 6, 0),
  ('Sugerencias de Kaa', 'Realiza pequeños depósitos en la alcancía de la Manada con el…', 'Realiza pequeños depósitos en la alcancía de la Manada con el propósito de obtener fondos y autofinanciar parte de los gastos de una actividad propuesta en la unidad.', 'basico', 14, 7, 0),
  ('Creando con Baloo y Bagheera', 'Pinta un mural', 'Pinta un mural (sobre una pared, un lienzo, un muro, papel, etc.) sin brochas ni pinceles, usando únicamente sus manos y pies.', 'basico', 15, 8, 0),
  ('Creando con Baloo y Bagheera', 'Realiza un trabajo manual de tema libre y de su propia creación,…', 'Realiza un trabajo manual de tema libre y de su propia creación, utilizando cualquiera de los siguientes medios de expresión: trabajo con papel y cartulina, modelado en arcilla, papel maché o material de desecho.', 'basico', 16, 8, 0),
  ('Hathi nos cuenta', 'Participa activamente en por lo menos tres', 'Participa activamente en por lo menos tres (3) ceremonias de Bandera durante las reuniones ordinarias del grupo.', 'basico', 17, 9, 0),
  ('Hathi nos cuenta', 'Conoce datos importantes del Escultismo y del Lobatismo.', 'Conoce datos importantes del Escultismo y del Lobatismo.', 'basico', 18, 9, 0),
  ('Hathi nos cuenta', 'Conoce datos importantes de la vida de Baden Powell.', 'Conoce datos importantes de la vida de Baden Powell.', 'basico', 19, 9, 0),
  ('Chil el Mensajero', 'Sabe y practica 3 canciones que se acompañen con movimientos del…', 'Sabe y practica 3 canciones que se acompañen con movimientos del cuerpo.', 'basico', 20, 10, 0),
  ('Chil el Mensajero', 'Describe una vivencia en secuencia mediante la elaboración de un…', 'Describe una vivencia en secuencia mediante la elaboración de un cuento, utilizando dibujos, recortes o fotografías.', 'basico', 21, 10, 0),
  ('Trae la noche en sus alas', 'Sabe leer un reloj digital.', 'Sabe leer un reloj digital.', 'basico', 22, 11, 0),
  ('Siempre lo Mejor', 'Ordena su morral y lo utiliza en actividades ordinarias,…', 'Ordena su morral y lo utiliza en actividades ordinarias, excursiones, paseos y acantonamientos.', 'basico', 23, 12, 0),
  ('Siempre lo Mejor', 'Asiste a las actividades de Manada con su equipo de «Siempre lo Mejor»', 'Asiste a las actividades de Manada con su equipo de «Siempre lo Mejor»: lápiz, papel, pañuelo y peine.', 'basico', 24, 12, 0)
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  grupo_orden = excluded.grupo_orden,
  grupo_minimo = excluded.grupo_minimo;

-- Etapa: Huella Alerta
with etapa as (
  insert into public.etapas (rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset)
  values (
    'manada',
    'manada_huella_alerta',
    'Huella Alerta',
    'Segunda huella del Lobato o Lobezna. Duración: 12 meses.',
    3,
    false,
    null
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
select
  etapa.id,
  v.grupo,
  v.nombre,
  v.descripcion,
  v.tipo::public.tipo_prueba,
  v.orden,
  v.grupo_orden,
  v.grupo_minimo
from etapa
cross join (values
  ('Raksha y Yo', 'Practica por iniciativa propia las reglas de higiene en…', 'Practica por iniciativa propia las reglas de higiene en acantonamientos y se preocupa por su apariencia en las actividades de Manada: estar peinado, llevar la ropa bien acomodada (lavada y planchada) y tener las garras limpias.', 'basico', 1, 1, 0),
  ('Raksha y Yo', 'Conoce y practica lo referente a la limpieza de alimentos.', 'Conoce y practica lo referente a la limpieza de alimentos.', 'basico', 2, 1, 0),
  ('Los habitantes de mi cubil', 'Realiza un árbol genealógico y ubica a su familia en él', 'Realiza un árbol genealógico y ubica a su familia en él (mínimo de 3 generaciones: abuelos, padres y el niño o la niña, incluyendo a sus hermanos).', 'basico', 3, 2, 0),
  ('Las lecciones de Baloo', 'Crea una historieta ejemplificando una manera de cumplir con la…', 'Crea una historieta ejemplificando una manera de cumplir con la Ley y la Promesa.', 'basico', 4, 3, 0),
  ('Las lecciones de Baloo', 'Realiza un dibujo identificando a dónde va con su familia a…', 'Realiza un dibujo identificando a dónde va con su familia a visitar a Dios.', 'basico', 5, 3, 0),
  ('Las lecciones de Baloo', 'Elabora un calendario y ubica en él los períodos de clases,…', 'Elabora un calendario y ubica en él los períodos de clases, actividades con la Manada, vacaciones y otras fechas importantes como Año Nuevo, Navidad, fechas patrias, etc.', 'basico', 6, 3, 0),
  ('Las lecciones de Baloo', 'Elabora con materiales diversos un reloj de manecillas y ubica en…', 'Elabora con materiales diversos un reloj de manecillas y ubica en él la hora en que realiza diversas actividades (dormir, jugar, comer, estudiar, ayudar a sus padres, etc.).', 'basico', 7, 3, 0),
  ('Explorando con Bagheera', 'Reconoce e identifica en actividades', 'Reconoce e identifica en actividades (ordinarias, excursiones y acantonamientos) la flor, el ave y el árbol nacional.', 'basico', 8, 4, 0),
  ('Explorando con Bagheera', 'En excursiones, identifica y describe seis especies entre animales…', 'En excursiones, identifica y describe seis especies entre animales y plantas.', 'basico', 9, 4, 0),
  ('Explorando con Bagheera', 'Elabora un mapa de su comunidad y ubica en él su casa y su local.', 'Elabora un mapa de su comunidad y ubica en él su casa y su local.', 'basico', 10, 4, 0),
  ('Explorando con Bagheera', 'Conoce y ubica los establecimientos cercanos a su casa y/o local', 'Conoce y ubica los establecimientos cercanos a su casa y/o local (por ejemplo: farmacia, abastos, policía, bomberos, defensa civil, correo, alcaldía, etc.).', 'basico', 11, 4, 0),
  ('Explorando con Bagheera', 'Sabe qué hacer en caso de que se extravíe cerca de su casa, en…', 'Sabe qué hacer en caso de que se extravíe cerca de su casa, en excursiones y/o paseos.', 'basico', 12, 4, 0),
  ('Explorando con Bagheera', 'Realiza lo siguiente', 'Realiza lo siguiente (2 de ellas):
Salto largo (no menos de 1 m).
Equilibrio en tablón (a poca altura del piso y no menos de 5 m de largo).
Salto en un pie (no menos de 10 m).
Salto de la cuerda (no menos de 3 minutos seguidos).', 'basico', 13, 4, 0),
  ('Hathi nos cuenta', 'Sabe cómo izar o arriar una bandera en un asta, o desplegarla en…', 'Sabe cómo izar o arriar una bandera en un asta, o desplegarla en una ventana o balcón.', 'basico', 14, 5, 0),
  ('Hathi nos cuenta', 'Continúa participando activamente en las ceremonias de Bandera del…', 'Continúa participando activamente en las ceremonias de Bandera del Grupo Scout.', 'basico', 15, 5, 0),
  ('El pueblo libre del Seonee', 'Conoce la historia de su Grupo y Manada.', 'Conoce la historia de su Grupo y Manada.', 'basico', 16, 6, 0),
  ('El lenguaje de la selva', 'Construye un segmento de ciudad a escala con calles, avenidas,…', 'Construye un segmento de ciudad a escala con calles, avenidas, señales, etc., y participa en un simulacro de una jornada de tránsito.', 'basico', 17, 7, 0),
  ('Creando con Baloo y Bagheera', 'Elabora un objeto utilitario escogido libremente.', 'Elabora un objeto utilitario escogido libremente.', 'basico', 18, 8, 0),
  ('Distinguiendo con Mang', 'Participa en juegos de los sentidos, distinguiendo correctamente', 'Participa en juegos de los sentidos, distinguiendo correctamente (entre no menos de 4 por tipo) sabores, olores, texturas, sonidos y formas, expresando cuáles son los elementos utilizados y sus propiedades básicas (salado, dulce, frío, rugoso, amargo, caliente, etc.).', 'basico', 19, 9, 0),
  ('Distinguiendo con Mang', 'Describe, por medio de uno de los siguientes medios —pintura,…', 'Describe, por medio de uno de los siguientes medios —pintura, collage, representación, canción o relato—, las diferencias entre su cuerpo y el de otros.', 'basico', 20, 9, 0),
  ('El Correo de la selva', 'Expresa verbalmente o gestualmente', 'Expresa verbalmente o gestualmente (mímica, por ejemplo) una vivencia, exponiendo los hechos en secuencia.', 'basico', 21, 10, 0),
  ('El Correo de la selva', 'Sabe y practica un mínimo de 3 canciones que se acompañen con…', 'Sabe y practica un mínimo de 3 canciones que se acompañen con movimientos de las manos.', 'basico', 22, 10, 0),
  ('Siempre lo Mejor', 'Incluye dentro de su morral un equipo elemental de costura y…', 'Incluye dentro de su morral un equipo elemental de costura y demuestra que sabe usarlo cosiendo un botón, reparando una perforación en una tela y/o zurciendo una media.', 'basico', 23, 11, 0),
  ('El tesoro de Nag', 'Se plantea la meta de comprarse algo en un período de tiempo…', 'Se plantea la meta de comprarse algo en un período de tiempo determinado y ahorra para obtenerlo, apartando de su mesada, haciendo pequeños encargos y/o recolectando y luego vendiendo material reciclable.', 'basico', 24, 12, 0),
  ('El tesoro de Nag', 'Entiende como una forma de ahorro el cuidado de sus libros, ropa,…', 'Entiende como una forma de ahorro el cuidado de sus libros, ropa, zapatos, etc., y está en capacidad de donar a alguna institución aquellos que estén en buen estado.', 'basico', 25, 12, 0)
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  grupo_orden = excluded.grupo_orden,
  grupo_minimo = excluded.grupo_minimo;

-- Etapa: Huella Ágil
with etapa as (
  insert into public.etapas (rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset)
  values (
    'manada',
    'manada_huella_agil',
    'Huella Ágil',
    'Tercera huella del Lobato o Lobezna. Duración: 8 meses.',
    4,
    false,
    null
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
select
  etapa.id,
  v.grupo,
  v.nombre,
  v.descripcion,
  v.tipo::public.tipo_prueba,
  v.orden,
  v.grupo_orden,
  v.grupo_minimo
from etapa
cross join (values
  ('Raksha y Yo', 'Utiliza durante las actividades las normas del buen hablante y…', 'Utiliza durante las actividades las normas del buen hablante y buen oyente.', 'basico', 1, 1, 0),
  ('Raksha y Yo', 'Mantiene un comportamiento adecuado en la mesa y hace uso de las…', 'Mantiene un comportamiento adecuado en la mesa y hace uso de las normas de cortesía.', 'basico', 2, 1, 0),
  ('Raksha y Yo', 'Mantiene una postura adecuada al sentarse, caminar y levantar peso.', 'Mantiene una postura adecuada al sentarse, caminar y levantar peso.', 'basico', 3, 1, 0),
  ('Las lecciones de Baloo', 'Ejemplifica formas en que aplica la Ley de la Manada en su vida…', 'Ejemplifica formas en que aplica la Ley de la Manada en su vida diaria, a través de uno de los siguientes medios: pintura, collage, representación, canción o relato.', 'basico', 4, 2, 0),
  ('Las lecciones de Baloo', 'Elabora un horario de sus actividades diarias.', 'Elabora un horario de sus actividades diarias.', 'basico', 5, 2, 0),
  ('Las enseñanzas de Bagheera', 'Dibuja un mapa de su Estado y ubica su ciudad en él.', 'Dibuja un mapa de su Estado y ubica su ciudad en él.', 'basico', 6, 3, 0),
  ('Las enseñanzas de Bagheera', 'Demuestra que sabe usar un teléfono público.', 'Demuestra que sabe usar un teléfono público.', 'basico', 7, 3, 0),
  ('Las enseñanzas de Bagheera', 'Hace el rizo plano y el ballestrinque, y conoce su utilidad.', 'Hace el rizo plano y el ballestrinque, y conoce su utilidad.', 'basico', 8, 3, 0),
  ('Las enseñanzas de Bagheera', 'Realiza una carrera llevando un testigo, sabe saltar la cuerda, el…', 'Realiza una carrera llevando un testigo, sabe saltar la cuerda, el salto del burro y sabe driblar una pelota con los pies o las manos (2 de estas).', 'basico', 9, 3, 0),
  ('Hathi nos cuenta', 'Conoce y elabora el plato típico nacional y 2 platos típicos de su…', 'Conoce y elabora el plato típico nacional y 2 platos típicos de su región.', 'basico', 10, 4, 0),
  ('Hathi nos cuenta', 'Sabe doblar la Bandera Nacional y la Bandera de su Grupo.', 'Sabe doblar la Bandera Nacional y la Bandera de su Grupo.', 'basico', 11, 4, 0),
  ('Hathi nos cuenta', 'Continúa participando en ceremonias de Bandera.', 'Continúa participando en ceremonias de Bandera.', 'basico', 12, 4, 0),
  ('Hathi nos cuenta', 'Representa un baile o canción tradicional venezolano.', 'Representa un baile o canción tradicional venezolano.', 'basico', 13, 4, 0),
  ('Jugando con Baloo', 'Practica algunos juegos tradicionales venezolanos entre', 'Practica algunos juegos tradicionales venezolanos entre: perinola, yoyo, gurrufío, trompo, metras, carruchas, chapitas, papagayo, la ere, el escondite, cero-contra-por-cero, policía y ladrón, palmaditas, palito mantequillero, el gato y el ratón.', 'basico', 14, 5, 0),
  ('Paseando por la Selva', 'Usa adecuadamente el transporte público para trasladarse durante…', 'Usa adecuadamente el transporte público para trasladarse durante paseos, visitas, excursiones y acantonamientos.', 'basico', 15, 6, 0),
  ('Paseando por la Selva', 'Representa cómo actuar en caso de tener que llamar a la policía, a…', 'Representa cómo actuar en caso de tener que llamar a la policía, a los bomberos, etc.', 'basico', 16, 6, 0),
  ('Hermano Gris aconseja', 'Se hace cargo de un animal, planta o colonia de insectos de su…', 'Se hace cargo de un animal, planta o colonia de insectos de su escuela, edificio, casa o comunidad durante por lo menos un (1) mes, prestándole los cuidados necesarios para que crezcan sanos.', 'basico', 17, 7, 0),
  ('Trabajando como el pueblo diminuto', 'Participa junto a la Manada en un servicio al local del Grupo,…', 'Participa junto a la Manada en un servicio al local del Grupo, para contribuir al mantenimiento y buen uso de los equipos.', 'basico', 18, 8, 0),
  ('Siempre lo Mejor', 'Incluye en su morral un equipo básico de primeros auxilios,…', 'Incluye en su morral un equipo básico de primeros auxilios, conociendo su uso para atender heridas simples (pequeñas cortadas, raspaduras, quemaduras leves), picaduras y torceduras; y lo lleva a actividades ordinarias, excursiones y acantonamientos.', 'basico', 19, 9, 0),
  ('Siempre lo Mejor', 'Elabora una lista de teléfonos de emergencia y sabe cuándo y cómo…', 'Elabora una lista de teléfonos de emergencia y sabe cuándo y cómo recurrir a los diferentes organismos de socorro.', 'basico', 20, 9, 0),
  ('Economía con Nag', 'Demuestra, contra dos facturas sucesivas de luz, teléfono o agua', 'Demuestra, contra dos facturas sucesivas de luz, teléfono o agua (de un mes al otro), que ayudó a disminuir los gastos de servicios de su casa y/o local limitando su uso, y explica cómo lo logró.', 'basico', 21, 10, 0)
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  grupo_orden = excluded.grupo_orden,
  grupo_minimo = excluded.grupo_minimo;

-- Etapa: Huella Libre
with etapa as (
  insert into public.etapas (rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset)
  values (
    'manada',
    'manada_huella_libre',
    'Huella Libre',
    'Última huella del Lobato o Lobezna. Duración: 8 meses.',
    5,
    false,
    null
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
select
  etapa.id,
  v.grupo,
  v.nombre,
  v.descripcion,
  v.tipo::public.tipo_prueba,
  v.orden,
  v.grupo_orden,
  v.grupo_minimo
from etapa
cross join (values
  ('Enseñando el lenguaje de la selva', 'Se hace cargo de un Lobezna o Lobato menor que él en un transporte…', 'Se hace cargo de un Lobezna o Lobato menor que él en un transporte público.', 'basico', 1, 1, 0),
  ('Aplicando lo aprendido con Bagheera', 'Elabora una brújula marcando en ella los cuatro puntos cardinales…', 'Elabora una brújula marcando en ella los cuatro puntos cardinales y la usa para ubicar su casa, su local, etc.', 'basico', 2, 2, 0),
  ('Aplicando lo aprendido con Bagheera', 'Hace la Vuelta de Escota y el As de Guía, y conoce su utilidad.', 'Hace la Vuelta de Escota y el As de Guía, y conoce su utilidad.', 'basico', 3, 2, 0),
  ('Aplicando lo aprendido con Bagheera', 'Realiza lo siguiente', 'Realiza lo siguiente (2 de estas):
Lanza una pelota pequeña a 7 m de distancia y le acierta a un espacio no mayor de 1 metro cuadrado.
Atrapa una pelota de béisbol a 10 m de distancia.
Realiza una carrera con obstáculos no menor de 50 m.
Demuestra su plasticidad con elementos tales como cintas, mazos o bolas.
Realiza una serie de ejercicios de gimnasia por un mínimo de 5 minutos.', 'basico', 4, 2, 0),
  ('Costumbres de la Selva', 'Representa de qué forma se identifica con su país a través de un…', 'Representa de qué forma se identifica con su país a través de un baile, tradición, ropas o canciones.', 'basico', 5, 3, 0),
  ('Trabajando como el pueblo diminuto', 'Participa en un proyecto con la Manada donde plantea cómo mejorar…', 'Participa en un proyecto con la Manada donde plantea cómo mejorar el ambiente natural de un lugar específico (local de reunión, parque, escuela, etc.) mediante actividades de reforestación, elaboración de carteles y otras.', 'basico', 6, 4, 0),
  ('Trabajando como el pueblo diminuto', 'Participa junto a la Manada en un servicio a su comunidad', 'Participa junto a la Manada en un servicio a su comunidad (pintado de paredes, jornadas de la asociación de vecinos, etc.).', 'basico', 7, 4, 0),
  ('Siempre lo Mejor', 'Demuestra con la práctica el uso del equipo «Siempre lo Mejor» y…', 'Demuestra con la práctica el uso del equipo «Siempre lo Mejor» y ayuda a los más pequeños a crear uno.', 'basico', 8, 5, 0),
  ('Curando a Wontolla', 'Demuestra que conoce el tratamiento de primeros auxilios para…', 'Demuestra que conoce el tratamiento de primeros auxilios para hemorragias nasales, vendaje de muñeca y cabestrillo.', 'basico', 9, 6, 0),
  ('En la noche cuando la luna', 'Pernocta en carpa en compañía de los Viejos Lobos durante una…', 'Pernocta en carpa en compañía de los Viejos Lobos durante una noche, sugiere un menú balanceado y ayuda a preparar una de las comidas.', 'basico', 10, 7, 0),
  ('En la noche cuando la luna', 'Hace una fogata y sabe encenderla, mantenerla y apagarla…', 'Hace una fogata y sabe encenderla, mantenerla y apagarla correctamente.', 'basico', 11, 7, 0)
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  grupo_orden = excluded.grupo_orden,
  grupo_minimo = excluded.grupo_minimo;

-- Etapa: Lobo Saltarín
with etapa as (
  insert into public.etapas (rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset)
  values (
    'manada',
    'manada_lobo_saltarin',
    'Lobo Saltarín',
    'Máxima insignia de la Manada. Incluye la desvinculación hacia Tropa. Duración: 6 meses máximo.',
    6,
    true,
    null
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
select
  etapa.id,
  v.grupo,
  v.nombre,
  v.descripcion,
  v.tipo::public.tipo_prueba,
  v.orden,
  v.grupo_orden,
  v.grupo_minimo
from etapa
cross join (values
  ('Reflexiones con KAA', 'Entiende y expresa lo bueno y lo malo que tiene su país, y propone…', 'Entiende y expresa lo bueno y lo malo que tiene su país, y propone soluciones a algún problema de su comunidad.', 'basico', 1, 1, 0),
  ('Reflexiones con KAA', 'Demuestra mediante acciones que es capaz de administrar su dinero…', 'Demuestra mediante acciones que es capaz de administrar su dinero en forma adecuada y conoce la importancia de no malgastarlo.', 'basico', 2, 1, 0),
  ('Mirando Hacia los Bosques', 'Investiga acerca de los valores Scouts y los compara con los de la…', 'Investiga acerca de los valores Scouts y los compara con los de la Manada.', 'basico', 3, 2, 0),
  ('Mirando Hacia los Bosques', 'Ayuda a un Lobato o Lobezna a pasar pruebas que él o ella domina.', 'Ayuda a un Lobato o Lobezna a pasar pruebas que él o ella domina.', 'basico', 4, 2, 0),
  ('Desvinculación — Paso a Tropa', 'Participa en cuatro', 'Participa en cuatro (4) actividades de la Tropa, interactuando cada semana con una patrulla diferente.', 'basico', 5, 3, 0),
  ('Desvinculación — Paso a Tropa', 'Conoce las pruebas de la etapa de «Aventurero» asesorado por un…', 'Conoce las pruebas de la etapa de «Aventurero» asesorado por un miembro de la Tropa.', 'basico', 6, 3, 0)
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  grupo_orden = excluded.grupo_orden,
  grupo_minimo = excluded.grupo_minimo;

commit;

-- ===== 0007_catalog_read_cross_rama.sql =====
-- Bitácora — Lectura del catálogo entre ramas
-- Un joven de Tropa puede previsualizar Manada/Clan sin poder escribir evidencias
-- en esas ramas. Las políticas de evidencias y los triggers siguen restringiendo
-- la escritura a la rama del perfil.

begin;

drop policy if exists "pruebas_select_catalog_ramas" on public.pruebas;

create policy "pruebas_select_catalog_ramas"
on public.pruebas for select
to authenticated
using (
  public.is_admin()
  or public.current_rama() in ('manada', 'tropa', 'clan')
);

commit;

-- ===== 0008_manada_insignias.sql =====
-- Bitácora — Insignias de Manada extraídas de los PDFs
-- Se guardan como assets locales y se referencian desde etapas.

begin;

update public.etapas
set insignia_asset = 'assets/insignias/manada/lobato.jpeg'
where rama = 'manada' and codigo = 'manada_lobato';

update public.etapas
set insignia_asset = 'assets/insignias/manada/huella_fresca.jpeg'
where rama = 'manada' and codigo = 'manada_huella_fresca';

update public.etapas
set insignia_asset = 'assets/insignias/manada/huella_alerta.jpeg'
where rama = 'manada' and codigo = 'manada_huella_alerta';

update public.etapas
set insignia_asset = 'assets/insignias/manada/huella_agil.jpeg'
where rama = 'manada' and codigo = 'manada_huella_agil';

update public.etapas
set insignia_asset = 'assets/insignias/manada/huella_libre.jpeg'
where rama = 'manada' and codigo = 'manada_huella_libre';

update public.etapas
set insignia_asset = 'assets/insignias/manada/lobo_saltarin.jpeg'
where rama = 'manada' and codigo = 'manada_lobo_saltarin';

commit;

-- ===== 0009_seed_clan.sql =====
-- Bitácora — Catálogo compartido de Clan
-- 3 áreas, 17 subáreas y 204 actividades. Es idempotente.

begin;

-- Cuotas por etapa
alter table public.etapas
  add column if not exists basicos_requeridos integer not null default 0;
alter table public.etapas
  add column if not exists opcionales_requeridos integer not null default 0;
alter table public.etapas
  add column if not exists personales_requeridos integer not null default 0;

alter table public.etapas
  drop constraint if exists etapas_basicos_requeridos_check;
alter table public.etapas
  add constraint etapas_basicos_requeridos_check check (basicos_requeridos >= 0);
alter table public.etapas
  drop constraint if exists etapas_opcionales_requeridos_check;
alter table public.etapas
  add constraint etapas_opcionales_requeridos_check check (opcionales_requeridos >= 0);
alter table public.etapas
  drop constraint if exists etapas_personales_requeridos_check;
alter table public.etapas
  add constraint etapas_personales_requeridos_check check (personales_requeridos >= 0);

create table if not exists public.clan_actividades (
  id uuid primary key default gen_random_uuid(),
  area text not null check (length(btrim(area)) > 0),
  area_orden integer not null check (area_orden > 0),
  subarea text not null check (length(btrim(subarea)) > 0),
  subarea_orden integer not null check (subarea_orden > 0),
  nombre text not null check (length(btrim(nombre)) > 0),
  descripcion text not null check (length(btrim(descripcion)) > 0),
  tipo public.tipo_prueba not null,
  orden integer not null check (orden > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint clan_actividades_orden_unique unique (orden)
);

create index if not exists clan_actividades_area_idx
  on public.clan_actividades (area_orden, subarea_orden, orden);

-- Etapas de Clan
insert into public.etapas (
  rama, codigo, nombre, descripcion, orden, es_maxima_insignia,
  insignia_asset, basicos_requeridos, opcionales_requeridos, personales_requeridos
) values (
  'clan',
  'clan_precursor',
  'Precursor(a)',
  'Etapa de ingreso y compromiso inicial. Duración: 4 a 6 semanas.',
  1,
  false,
  null,
  2,
  2,
  0
)
on conflict (rama, codigo) do update set
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  orden = excluded.orden,
  es_maxima_insignia = excluded.es_maxima_insignia,
  basicos_requeridos = excluded.basicos_requeridos,
  opcionales_requeridos = excluded.opcionales_requeridos,
  personales_requeridos = excluded.personales_requeridos;

insert into public.etapas (
  rama, codigo, nombre, descripcion, orden, es_maxima_insignia,
  insignia_asset, basicos_requeridos, opcionales_requeridos, personales_requeridos
) values (
  'clan',
  'clan_expedicionario',
  'Expedicionario(a)',
  'Etapa de expedición y proyección comunitaria. Duración: 14 meses.',
  2,
  false,
  null,
  12,
  9,
  0
)
on conflict (rama, codigo) do update set
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  orden = excluded.orden,
  es_maxima_insignia = excluded.es_maxima_insignia,
  basicos_requeridos = excluded.basicos_requeridos,
  opcionales_requeridos = excluded.opcionales_requeridos,
  personales_requeridos = excluded.personales_requeridos;

insert into public.etapas (
  rama, codigo, nombre, descripcion, orden, es_maxima_insignia,
  insignia_asset, basicos_requeridos, opcionales_requeridos, personales_requeridos
) values (
  'clan',
  'clan_descubridor',
  'Descubridor(a)',
  'Etapa de descubrimiento y perseverancia. Duración: 14 meses.',
  3,
  false,
  null,
  9,
  6,
  0
)
on conflict (rama, codigo) do update set
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  orden = excluded.orden,
  es_maxima_insignia = excluded.es_maxima_insignia,
  basicos_requeridos = excluded.basicos_requeridos,
  opcionales_requeridos = excluded.opcionales_requeridos,
  personales_requeridos = excluded.personales_requeridos;

insert into public.etapas (
  rama, codigo, nombre, descripcion, orden, es_maxima_insignia,
  insignia_asset, basicos_requeridos, opcionales_requeridos, personales_requeridos
) values (
  'clan',
  'clan_fundador',
  'Fundador(a)',
  'Etapa de creación y elección de ruta. Duración: 14 meses.',
  4,
  false,
  null,
  6,
  9,
  3
)
on conflict (rama, codigo) do update set
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  orden = excluded.orden,
  es_maxima_insignia = excluded.es_maxima_insignia,
  basicos_requeridos = excluded.basicos_requeridos,
  opcionales_requeridos = excluded.opcionales_requeridos,
  personales_requeridos = excluded.personales_requeridos;

insert into public.etapas (
  rama, codigo, nombre, descripcion, orden, es_maxima_insignia,
  insignia_asset, basicos_requeridos, opcionales_requeridos, personales_requeridos
) values (
  'clan',
  'clan_rover_ciudadano',
  'Rover Ciudadano',
  'Máxima insignia del Clan. Duración: 6 a 8 meses.',
  5,
  true,
  null,
  0,
  9,
  3
)
on conflict (rama, codigo) do update set
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  orden = excluded.orden,
  es_maxima_insignia = excluded.es_maxima_insignia,
  basicos_requeridos = excluded.basicos_requeridos,
  opcionales_requeridos = excluded.opcionales_requeridos,
  personales_requeridos = excluded.personales_requeridos;

-- Actividades compartidas
insert into public.clan_actividades (
  area, area_orden, subarea, subarea_orden, nombre, descripcion, tipo, orden
) values
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Participa en las ceremonias de su religión.', 'Participa en las ceremonias de su religión.', 'basico', 1),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Participa en actividades o grupos juveniles de su religión.', 'Participa en actividades o grupos juveniles de su religión.', 'basico', 2),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Aplica los preceptos de la fe que profesa en su vida personal.', 'Aplica los preceptos de la fe que profesa en su vida personal.', 'basico', 3),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Mantiene contacto permanente con su guía espiritual.', 'Mantiene contacto permanente con su guía espiritual.', 'basico', 4),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Planifica un proyecto de servicio a su religión.', 'Planifica un proyecto de servicio a su religión.', 'basico', 5),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Participa en dos', 'Participa en dos (2) campañas humanitarias.', 'basico', 6),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Actúa como evangelizador.', 'Actúa como evangelizador.', 'opcional', 7),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Conoce dogmas de otras religiones.', 'Conoce dogmas de otras religiones.', 'opcional', 8),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Participa en servicios a su religión.', 'Participa en servicios a su religión.', 'opcional', 9),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Planifica y ejecuta actividades de introspección con jóvenes de su…', 'Planifica y ejecuta actividades de introspección con jóvenes de su religión.', 'opcional', 10),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Se interesa por las congregaciones religiosas de su religión.', 'Se interesa por las congregaciones religiosas de su religión.', 'opcional', 11),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Fomenta paseos con niños de su misma religión.', 'Fomenta paseos con niños de su misma religión.', 'opcional', 12),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Asume sus obligaciones en el hogar, por negociación con sus padres.', 'Asume sus obligaciones en el hogar, por negociación con sus padres.', 'basico', 13),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Dirige un proyecto en su hogar', 'Dirige un proyecto en su hogar (pintura, reparaciones eléctricas, etc.).', 'basico', 14),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Promueve las actividades de convivencia familiar.', 'Promueve las actividades de convivencia familiar.', 'basico', 15),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Mantiene la armonía en su núcleo familiar.', 'Mantiene la armonía en su núcleo familiar.', 'basico', 16),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Organiza un paseo con su núcleo familiar.', 'Organiza un paseo con su núcleo familiar.', 'basico', 17),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Realiza una actividad con su familia donde cada uno elabore un…', 'Realiza una actividad con su familia donde cada uno elabore un plato diferente.', 'basico', 18),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Participa en convivencias familiares organizadas por jóvenes.', 'Participa en convivencias familiares organizadas por jóvenes.', 'opcional', 19),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Induce a los miembros de su núcleo familiar a tomar cursos de…', 'Induce a los miembros de su núcleo familiar a tomar cursos de Autoestima y Relaciones Humanas.', 'opcional', 20),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Ayuda a orientar a un familiar o amigo cercano con problemas de…', 'Ayuda a orientar a un familiar o amigo cercano con problemas de conducta.', 'opcional', 21),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Realiza una actividad con su unidad donde se destaquen los valores…', 'Realiza una actividad con su unidad donde se destaquen los valores propios de la familia.', 'opcional', 22),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Organiza una actividad', 'Organiza una actividad (fiesta, reunión, etc.) en la cual participe su familia cercana.', 'opcional', 23),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Induce a los miembros de su familia a que participen en…', 'Induce a los miembros de su familia a que participen en actividades de su Grupo Scout.', 'opcional', 24),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Interviene en alguna actividad de su colectividad', 'Interviene en alguna actividad de su colectividad (periódico, cartelera, Junta de Condominio).', 'basico', 25),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Participa en actividades para mejorar su comunidad.', 'Participa en actividades para mejorar su comunidad.', 'basico', 26),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Promueve la creación de un centro juvenil dentro de su comunidad.', 'Promueve la creación de un centro juvenil dentro de su comunidad.', 'basico', 27),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Participa en campeonatos desarrollados dentro de su comunidad.', 'Participa en campeonatos desarrollados dentro de su comunidad.', 'basico', 28),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Induce a los jóvenes de su comunidad a tomar cursos de…', 'Induce a los jóvenes de su comunidad a tomar cursos de mejoramiento personal.', 'basico', 29),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Planifica con los miembros de su comunidad un servicio para…', 'Planifica con los miembros de su comunidad un servicio para mejorar algún sector de la misma.', 'basico', 30),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Ejecuta un servicio específico para mejorar el aspecto de un…', 'Ejecuta un servicio específico para mejorar el aspecto de un sector de su comunidad.', 'opcional', 31),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Defiende el desarrollo sustentable de la naturaleza', 'Defiende el desarrollo sustentable de la naturaleza; arboriza.', 'opcional', 32),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Defiende las áreas comunes de su comunidad.', 'Defiende las áreas comunes de su comunidad.', 'opcional', 33),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Participa con miembros de su comunidad en una campaña de vacunación.', 'Participa con miembros de su comunidad en una campaña de vacunación.', 'opcional', 34),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Crea una campaña de concienciación en su comunidad para mejorar la…', 'Crea una campaña de concienciación en su comunidad para mejorar la calidad de vida.', 'opcional', 35),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Realiza un evento en su comunidad e invita a las autoridades…', 'Realiza un evento en su comunidad e invita a las autoridades civiles de la parroquia para darlas a conocer.', 'opcional', 36),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Mejora su rendimiento académico en un punto.', 'Mejora su rendimiento académico en un punto.', 'basico', 37),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Aumenta la productividad en su trabajo en un 5 %.', 'Aumenta la productividad en su trabajo en un 5 %.', 'basico', 38),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Sirve de facilitador a un compañero de estudios que tenga…', 'Sirve de facilitador a un compañero de estudios que tenga dificultades para entender alguna materia que él domine.', 'basico', 39),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Crea un club de estudios.', 'Crea un club de estudios.', 'basico', 40),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Propone una mejora en su sistema de trabajo.', 'Propone una mejora en su sistema de trabajo.', 'basico', 41),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Aprende las reglas de seguridad industrial en su trabajo.', 'Aprende las reglas de seguridad industrial en su trabajo.', 'basico', 42),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Toma una materia o curso de verano.', 'Toma una materia o curso de verano.', 'opcional', 43),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Promueve cursos o convivencias de crecimiento personal.', 'Promueve cursos o convivencias de crecimiento personal.', 'opcional', 44),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Organiza foros, seminarios o charlas sobre temas importantes para…', 'Organiza foros, seminarios o charlas sobre temas importantes para su comunidad estudiantil o en el sitio donde trabaja.', 'opcional', 45),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Promueve y participa en la identificación de la empresa donde trabaja.', 'Promueve y participa en la identificación de la empresa donde trabaja.', 'opcional', 46),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Organiza campeonatos deportivos o culturales en la comunidad…', 'Organiza campeonatos deportivos o culturales en la comunidad estudiantil o en el lugar de trabajo.', 'opcional', 47),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Organiza cooperativas para formar una biblioteca o mejora la…', 'Organiza cooperativas para formar una biblioteca o mejora la existente en su lugar de estudio.', 'opcional', 48),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Se integra a la Comunidad Bolivariana de su liceo o universidad.', 'Se integra a la Comunidad Bolivariana de su liceo o universidad.', 'basico', 49),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Realiza investigaciones sobre sus raíces históricas.', 'Realiza investigaciones sobre sus raíces históricas.', 'basico', 50),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Busca información sobre los cambios de los procesos en el país y…', 'Busca información sobre los cambios de los procesos en el país y los representa.', 'basico', 51),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Conoce una zona histórica de su región y verbaliza su significado.', 'Conoce una zona histórica de su región y verbaliza su significado.', 'basico', 52),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Enumera sus deberes y derechos de ciudadano.', 'Enumera sus deberes y derechos de ciudadano.', 'basico', 53),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Demuestra el conocimiento sobre las ceremonias a los símbolos patrios.', 'Demuestra el conocimiento sobre las ceremonias a los símbolos patrios.', 'basico', 54),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Participa en cursos, seminarios o eventos que refuerzan la…', 'Participa en cursos, seminarios o eventos que refuerzan la venezolanidad.', 'opcional', 55),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Se prepara para actuar como guía histórico en su región.', 'Se prepara para actuar como guía histórico en su región.', 'opcional', 56),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Asume la defensa de sus derechos y obligaciones.', 'Asume la defensa de sus derechos y obligaciones.', 'opcional', 57),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Participa en las elecciones nacionales o regionales ejerciendo su…', 'Participa en las elecciones nacionales o regionales ejerciendo su derecho al voto.', 'opcional', 58),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Participa en campañas en pro de la Identidad Nacional presentando…', 'Participa en campañas en pro de la Identidad Nacional presentando su nombre a la colectividad.', 'opcional', 59),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Elabora y ejecuta con los miembros de su unidad un proyecto de…', 'Elabora y ejecuta con los miembros de su unidad un proyecto de servicio a una comunidad indígena.', 'opcional', 60),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Sabe ejecutar las técnicas básicas de Campismo.', 'Sabe ejecutar las técnicas básicas de Campismo.', 'basico', 61),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Participa activamente en un curso de Vivencia al Aire Libre.', 'Participa activamente en un curso de Vivencia al Aire Libre.', 'basico', 62),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Toma un curso básico de rescate y salvamento.', 'Toma un curso básico de rescate y salvamento.', 'basico', 63),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Adquiere las técnicas básicas de Primeros Auxilios.', 'Adquiere las técnicas básicas de Primeros Auxilios.', 'basico', 64),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Sirve de sinodal de campismo a las unidades intermedias.', 'Sirve de sinodal de campismo a las unidades intermedias.', 'basico', 65),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Sirve de sinodal a las unidades menores en Primeros Auxilios.', 'Sirve de sinodal a las unidades menores en Primeros Auxilios.', 'basico', 66),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Participa en un curso de supervivencia', 'Participa en un curso de supervivencia (Campismo Avanzado).', 'opcional', 67),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Demuestra a su unidad lo aprendido en un curso de campismo.', 'Demuestra a su unidad lo aprendido en un curso de campismo.', 'opcional', 68),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Se especializa en un curso de Rescate y Salvamento.', 'Se especializa en un curso de Rescate y Salvamento.', 'opcional', 69),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Demuestra a su unidad lo aprendido en Primeros Auxilios.', 'Demuestra a su unidad lo aprendido en Primeros Auxilios.', 'opcional', 70),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Prepara y dicta charlas de Primeros Auxilios a las unidades…', 'Prepara y dicta charlas de Primeros Auxilios a las unidades intermedias.', 'opcional', 71),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Prepara y dicta charlas de Rescate y Salvamento a las unidades…', 'Prepara y dicta charlas de Rescate y Salvamento a las unidades intermedias.', 'opcional', 72),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Sabe ejecutar limpiamente los nudos', 'Sabe ejecutar limpiamente los nudos: Rizo plano, As de Guía, Margarita y Vuelta de Escota.', 'basico', 73),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Elabora limpiamente todas las construcciones de un campamento.', 'Elabora limpiamente todas las construcciones de un campamento.', 'basico', 74),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Ejecuta perfectamente tres', 'Ejecuta perfectamente tres (3) amarres y diez (10) nudos.', 'basico', 75),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Sabe armar un refugio con elementos naturales y organiza…', 'Sabe armar un refugio con elementos naturales y organiza perfectamente su morral.', 'basico', 76),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Demuestra el uso correcto de las herramientas en un campamento.', 'Demuestra el uso correcto de las herramientas en un campamento.', 'basico', 77),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Enseña a un joven de su unidad por lo menos diez', 'Enseña a un joven de su unidad por lo menos diez (10) nudos y tres (3) amarres.', 'basico', 78),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Actúa como instructor en un campamento de ramas menores en la…', 'Actúa como instructor en un campamento de ramas menores en la construcción de una torre de observación (4 m).', 'opcional', 79),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Elabora una exposición en su grupo con maquetas a escala de un…', 'Elabora una exposición en su grupo con maquetas a escala de un campamento.', 'opcional', 80),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Elabora en un campamento una construcción de Pionerismo Francés.', 'Elabora en un campamento una construcción de Pionerismo Francés.', 'opcional', 81),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Toma un curso de cocina primitiva.', 'Toma un curso de cocina primitiva.', 'opcional', 82),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Elabora en un campamento por lo menos tres', 'Elabora en un campamento por lo menos tres (3) comidas sin utensilios convencionales.', 'opcional', 83),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Asume el cargo de intendente de la unidad por lo menos seis', 'Asume el cargo de intendente de la unidad por lo menos seis (6) meses.', 'opcional', 84),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Toma un curso de especialización en el área que más le atraiga.', 'Toma un curso de especialización en el área que más le atraiga.', 'basico', 85),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Participa activamente en un Seminario de Actividades Rover.', 'Participa activamente en un Seminario de Actividades Rover.', 'basico', 86),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Toma un curso acerca de nuevas tecnologías.', 'Toma un curso acerca de nuevas tecnologías.', 'basico', 87),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Se reúne con profesionales de distintas áreas para definir su real…', 'Se reúne con profesionales de distintas áreas para definir su real vocación.', 'basico', 88),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Planifica, organiza y ejecuta por lo menos dos actividades de las…', 'Planifica, organiza y ejecuta por lo menos dos actividades de las propuestas como Actividades Rover.', 'basico', 89),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Demuestra ante su unidad el alcance de las nuevas tecnologías.', 'Demuestra ante su unidad el alcance de las nuevas tecnologías.', 'basico', 90),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Demuestra a los miembros de su unidad lo aprendido en su especialidad.', 'Demuestra a los miembros de su unidad lo aprendido en su especialidad.', 'opcional', 91),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Se especializa en una de las áreas de comunicación.', 'Se especializa en una de las áreas de comunicación.', 'opcional', 92),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Toma parte activa en la planificación de un evento regional.', 'Toma parte activa en la planificación de un evento regional.', 'opcional', 93),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Crea un tipo de comunicación y lo enseña a los miembros de su unidad.', 'Crea un tipo de comunicación y lo enseña a los miembros de su unidad.', 'opcional', 94),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Planifica y ejecuta una actividad del Jamboree del Aire donde…', 'Planifica y ejecuta una actividad del Jamboree del Aire donde participen por lo menos 30 miembros de su grupo.', 'opcional', 95),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Se especializa en la planificación y ejecución de actividades…', 'Se especializa en la planificación y ejecución de actividades multitudinarias de su rama.', 'opcional', 96),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Participa en dos excursiones de su unidad a sitios no explorados.', 'Participa en dos excursiones de su unidad a sitios no explorados.', 'basico', 97),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Sabe orientarse en un sitio despoblado por medios no convencionales.', 'Sabe orientarse en un sitio despoblado por medios no convencionales.', 'basico', 98),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Conoce el uso correcto de la Rosa de los Vientos.', 'Conoce el uso correcto de la Rosa de los Vientos.', 'basico', 99),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Ayuda a diseñar la caminata de un joven de su unidad y lo acompaña…', 'Ayuda a diseñar la caminata de un joven de su unidad y lo acompaña en la misma.', 'basico', 100),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Diseña y realiza una excursión por una zona inexplorada y la lleva…', 'Diseña y realiza una excursión por una zona inexplorada y la lleva a cabo con su unidad.', 'basico', 101),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Toma un curso de montañismo o similar.', 'Toma un curso de montañismo o similar.', 'basico', 102),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Visita dos poblaciones desconocidas para él y se vincula con sus…', 'Visita dos poblaciones desconocidas para él y se vincula con sus habitantes.', 'opcional', 103),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Se ofrece como voluntario para ayudar a un miembro de la rama…', 'Se ofrece como voluntario para ayudar a un miembro de la rama intermedia en actividades de exploración.', 'opcional', 104),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Conoce perfectamente por lo menos tres formas de comunicación no…', 'Conoce perfectamente por lo menos tres formas de comunicación no convencionales.', 'opcional', 105),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Busca sitios adecuados para futuros campamentos de su grupo o unidad.', 'Busca sitios adecuados para futuros campamentos de su grupo o unidad.', 'opcional', 106),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Participa activamente en un grupo excursionista de su comunidad.', 'Participa activamente en un grupo excursionista de su comunidad.', 'opcional', 107),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Promueve por lo menos dos actividades de exploración con otros Clanes.', 'Promueve por lo menos dos actividades de exploración con otros Clanes.', 'opcional', 108),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Participa en discusiones de Ley y Promesa Scout y expone sus…', 'Participa en discusiones de Ley y Promesa Scout y expone sus pareceres ante los miembros de su unidad.', 'basico', 109),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Participa en las discusiones del libro *Roverismo Hacia el Éxito*.', 'Participa en las discusiones del libro *Roverismo Hacia el Éxito*.', 'basico', 110),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Sirve como sinodal en las unidades menores.', 'Sirve como sinodal en las unidades menores.', 'basico', 111),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Asiste regularmente a las actividades de su grupo.', 'Asiste regularmente a las actividades de su grupo.', 'basico', 112),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Asume un cargo dentro del Consejo de su unidad por un mínimo de un…', 'Asume un cargo dentro del Consejo de su unidad por un mínimo de un año.', 'basico', 113),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Interviene en la planificación de las actividades de su unidad.', 'Interviene en la planificación de las actividades de su unidad.', 'basico', 114),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Sirve de tutor por lo menos a dos', 'Sirve de tutor por lo menos a dos (2) jóvenes que se inicien en la rama.', 'opcional', 115),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Escoge un libro no Scout o una película sobre crecimiento personal…', 'Escoge un libro no Scout o una película sobre crecimiento personal y lo discute en su unidad.', 'opcional', 116),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Se prepara adecuadamente para prestar un servicio a su grupo.', 'Se prepara adecuadamente para prestar un servicio a su grupo.', 'opcional', 117),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Participa activamente en un curso de Autoestima.', 'Participa activamente en un curso de Autoestima.', 'opcional', 118),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Forma parte del equipo de servicio en un curso de Autoestima.', 'Forma parte del equipo de servicio en un curso de Autoestima.', 'opcional', 119),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Respeta y acata las normas de su grupo y de su unidad.', 'Respeta y acata las normas de su grupo y de su unidad.', 'opcional', 120),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Participa en campañas de arborización en el lugar donde estudia o…', 'Participa en campañas de arborización en el lugar donde estudia o en el local de reunión.', 'basico', 121),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Promueve en su unidad la participación en cursos de conservación.', 'Promueve en su unidad la participación en cursos de conservación.', 'basico', 122),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Se responsabiliza en un proyecto para la mejora de un ambiente…', 'Se responsabiliza en un proyecto para la mejora de un ambiente natural deteriorado.', 'basico', 123),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Identifica los recursos con los cuales cuenta para la mejora del…', 'Identifica los recursos con los cuales cuenta para la mejora del medio ambiente que lo rodea y les saca el mejor provecho posible.', 'basico', 124),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Diseña y elabora un mural o grafiti alegórico al Conservacionismo…', 'Diseña y elabora un mural o grafiti alegórico al Conservacionismo en su local o comunidad.', 'basico', 125),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Hace un estudio sobre los materiales reciclables del sector que…', 'Hace un estudio sobre los materiales reciclables del sector que habita.', 'basico', 126),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Toma un curso de prevención de incendios forestales.', 'Toma un curso de prevención de incendios forestales.', 'opcional', 127),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Involucra a la comunidad y a su unidad en un proyecto ecológico…', 'Involucra a la comunidad y a su unidad en un proyecto ecológico creado por él y lo lleva a cabo.', 'opcional', 128),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Prepara y dicta una charla sobre prevención de incendios…', 'Prepara y dicta una charla sobre prevención de incendios forestales a las unidades menores.', 'opcional', 129),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Efectúa un estudio sobre la flora y fauna de Venezuela y dicta una…', 'Efectúa un estudio sobre la flora y fauna de Venezuela y dicta una charla sobre el tema a su unidad.', 'opcional', 130),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Diseña una campaña de reciclaje y la lleva a cabo con su unidad.', 'Diseña una campaña de reciclaje y la lleva a cabo con su unidad.', 'opcional', 131),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Elabora un proyecto acerca de cómo preservar nuestras etnias y lo…', 'Elabora un proyecto acerca de cómo preservar nuestras etnias y lo lleva a cabo.', 'opcional', 132),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Realiza una actividad al aire libre con miembros de su unidad y…', 'Realiza una actividad al aire libre con miembros de su unidad y demuestra cómo utilizar el tiempo libre eficientemente.', 'basico', 133),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Promociona un campeonato deportivo donde participen algunos de los…', 'Promociona un campeonato deportivo donde participen algunos de los miembros de su unidad.', 'basico', 134),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Induce a los miembros de su unidad a mejorar su fortaleza física…', 'Induce a los miembros de su unidad a mejorar su fortaleza física mediante actividades corporales.', 'basico', 135),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Planifica y ejecuta cómo ejercitarse diariamente de una manera…', 'Planifica y ejecuta cómo ejercitarse diariamente de una manera eficiente.', 'basico', 136),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Participa en dos excursiones de su unidad donde se ponga de…', 'Participa en dos excursiones de su unidad donde se ponga de manifiesto su fortaleza física.', 'basico', 137),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Prepara y dicta una charla a los miembros de su unidad sobre cómo…', 'Prepara y dicta una charla a los miembros de su unidad sobre cómo mantenerse físicamente sano.', 'basico', 138),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Forma parte de un equipo físico/deportivo de su comunidad.', 'Forma parte de un equipo físico/deportivo de su comunidad.', 'opcional', 139),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Participa en un curso de supervivencia, rappel, escalada libre o…', 'Participa en un curso de supervivencia, rappel, escalada libre o uno de su elección.', 'opcional', 140),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Toma un curso de Rescate y Salvamento.', 'Toma un curso de Rescate y Salvamento.', 'opcional', 141),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Sirve como sinodal por lo menos en dos actividades corporales en…', 'Sirve como sinodal por lo menos en dos actividades corporales en las unidades menores.', 'opcional', 142),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Se preocupa por el bienestar físico de los miembros de su unidad…', 'Se preocupa por el bienestar físico de los miembros de su unidad creando actividades para ello.', 'opcional', 143),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Conoce su organismo, lo conserva armónicamente en buen estado y…', 'Conoce su organismo, lo conserva armónicamente en buen estado y desarrolla sus posibilidades físicas.', 'opcional', 144),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Promueve dos', 'Promueve dos (2) salidas con su unidad a museos, sitios históricos, parques o exposiciones.', 'basico', 145),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Realiza un foro o charla de una actividad cultural.', 'Realiza un foro o charla de una actividad cultural.', 'basico', 146),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Diseña y ejecuta con su unidad una representación teatral donde se…', 'Diseña y ejecuta con su unidad una representación teatral donde se destaquen los valores Scouts.', 'basico', 147),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Diseña y ejecuta un cine-foro en su grupo.', 'Diseña y ejecuta un cine-foro en su grupo.', 'basico', 148),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Participa activamente en un evento cultural de su comunidad.', 'Participa activamente en un evento cultural de su comunidad.', 'basico', 149),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Participa en por lo menos dos', 'Participa en por lo menos dos (2) cursos artesanales.', 'basico', 150),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Induce a los miembros de su unidad a participar en cursos de…', 'Induce a los miembros de su unidad a participar en cursos de artesanía.', 'opcional', 151),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Promueve una exposición artesanal en su grupo.', 'Promueve una exposición artesanal en su grupo.', 'opcional', 152),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Organiza un concierto en el grupo Scout e invita a las…', 'Organiza un concierto en el grupo Scout e invita a las organizaciones juveniles del sector.', 'opcional', 153),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Organiza una fogata donde se inviten otras organizaciones juveniles.', 'Organiza una fogata donde se inviten otras organizaciones juveniles.', 'opcional', 154),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Se preocupa por adquirir habilidad en una actividad artesanal.', 'Se preocupa por adquirir habilidad en una actividad artesanal.', 'opcional', 155),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Organiza y participa en una feria artesanal de su grupo.', 'Organiza y participa en una feria artesanal de su grupo.', 'opcional', 156),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Practica un oficio que mejore su calidad de vida.', 'Practica un oficio que mejore su calidad de vida.', 'basico', 157),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Describe el proceso productivo al cual se ha vinculado y demuestra…', 'Describe el proceso productivo al cual se ha vinculado y demuestra cómo le beneficia.', 'basico', 158),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Induce a otros jóvenes de su grupo o comunidad que estén…', 'Induce a otros jóvenes de su grupo o comunidad que estén desocupados a integrarse a una ocupación.', 'basico', 159),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Expone las normas de seguridad industrial del lugar donde trabaja…', 'Expone las normas de seguridad industrial del lugar donde trabaja y explica por qué existen.', 'basico', 160),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Investiga las posibilidades de mejorar su trabajo.', 'Investiga las posibilidades de mejorar su trabajo.', 'basico', 161),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Asume la responsabilidad de su propia formación como ciudadano.', 'Asume la responsabilidad de su propia formación como ciudadano.', 'basico', 162),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Ayuda a un compañero a conseguir empleo.', 'Ayuda a un compañero a conseguir empleo.', 'opcional', 163),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Toma un curso para mejorar su calidad de vida', 'Toma un curso para mejorar su calidad de vida (computación, electrónica, etc.).', 'opcional', 164),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Elabora metas para superar el puesto que ocupa actualmente en su…', 'Elabora metas para superar el puesto que ocupa actualmente en su trabajo.', 'opcional', 165),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Diseña un proyecto para superar su producción en el sitio de…', 'Diseña un proyecto para superar su producción en el sitio de trabajo o estudio.', 'opcional', 166),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Identifica algunos medios para adquirir habilidades y contacta a…', 'Identifica algunos medios para adquirir habilidades y contacta a quienes las proveen.', 'opcional', 167),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Demuestra sus capacidades personales para desempeñar cualquier…', 'Demuestra sus capacidades personales para desempeñar cualquier labor en forma responsable.', 'opcional', 168),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Mantiene su documentación personal vigente.', 'Mantiene su documentación personal vigente.', 'basico', 169),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Da a conocer su grupo en la comunidad al ofertarse a la hora de…', 'Da a conocer su grupo en la comunidad al ofertarse a la hora de una actividad comunal.', 'basico', 170),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Integra a los miembros del Clan en actividades con sus amigos no…', 'Integra a los miembros del Clan en actividades con sus amigos no Scouts.', 'basico', 171),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Conoce y practica las normas de buena conducta.', 'Conoce y practica las normas de buena conducta.', 'basico', 172),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Participa en tres Noches Rovers o en un evento Nacional de la Rama…', 'Participa en tres Noches Rovers o en un evento Nacional de la Rama Mayor.', 'basico', 173),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Participa en un servicio en los campamentos de unidades intermedias', 'Participa en un servicio en los campamentos de unidades intermedias: Jamboree, Carepas, Cadipas, etc.', 'basico', 174),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Realiza visitas a instituciones nacionales', 'Realiza visitas a instituciones nacionales (ministerios, Congreso, etc.) y comprende la importancia de las mismas.', 'opcional', 175),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Se integra a grupos de bienestar comunitario.', 'Se integra a grupos de bienestar comunitario.', 'opcional', 176),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Participa activamente en actividades del Distrito.', 'Participa activamente en actividades del Distrito.', 'opcional', 177),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Participa activamente por un mes en actividades de otro Clan.', 'Participa activamente por un mes en actividades de otro Clan.', 'opcional', 178),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Se vincula a proyectos para la integración de los países.', 'Se vincula a proyectos para la integración de los países.', 'opcional', 179),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Mantiene contacto regular con miembros de la Hermandad Scout…', 'Mantiene contacto regular con miembros de la Hermandad Scout Mundial más allá de sus fronteras.', 'opcional', 180),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Induce a los miembros de su grupo Scout a participar en servicios…', 'Induce a los miembros de su grupo Scout a participar en servicios en su iglesia.', 'basico', 181),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Participa en una charla sobre la mística y el Espíritu Scout.', 'Participa en una charla sobre la mística y el Espíritu Scout.', 'basico', 182),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Participa en convivencias y encuentros con otros Clanes.', 'Participa en convivencias y encuentros con otros Clanes.', 'basico', 183),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Realiza una actividad de reflexión personal identificando sus…', 'Realiza una actividad de reflexión personal identificando sus fortalezas y debilidades.', 'basico', 184),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Demuestra los principios de su fe y el cumplimiento de los mismos.', 'Demuestra los principios de su fe y el cumplimiento de los mismos.', 'basico', 185),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Planifica formas de superación personal y se traza metas para…', 'Planifica formas de superación personal y se traza metas para cumplirlas.', 'basico', 186),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Ayuda a sus amigos a superar problemas.', 'Ayuda a sus amigos a superar problemas.', 'opcional', 187),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Realiza un servicio a la comunidad tomando en cuenta la proyección…', 'Realiza un servicio a la comunidad tomando en cuenta la proyección práctica y espiritual de los escollos.', 'opcional', 188),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Prepara espiritualmente a un hermano Scout que esté entrando a la…', 'Prepara espiritualmente a un hermano Scout que esté entrando a la rama mayor.', 'opcional', 189),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Escoge un grupo afín a sus intereses para lograr un mejor…', 'Escoge un grupo afín a sus intereses para lograr un mejor crecimiento espiritual.', 'opcional', 190),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Participa activamente en un retiro espiritual de su dogma de fe.', 'Participa activamente en un retiro espiritual de su dogma de fe.', 'opcional', 191),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Participa activamente en por lo menos dos servicios espirituales…', 'Participa activamente en por lo menos dos servicios espirituales de otra comunidad.', 'opcional', 192),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Dirige una mesa redonda o un foro donde se trate un tema de…', 'Dirige una mesa redonda o un foro donde se trate un tema de interés común.', 'basico', 193),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Participa activamente en la programación de las actividades de su…', 'Participa activamente en la programación de las actividades de su unidad.', 'basico', 194),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Participa en un curso de Toma de Decisiones.', 'Participa en un curso de Toma de Decisiones.', 'basico', 195),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Organiza y dirige por lo menos 3 Noches Rover.', 'Organiza y dirige por lo menos 3 Noches Rover.', 'basico', 196),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Dirige una actividad de comunicación', 'Dirige una actividad de comunicación (vídeo, mural, periódico, etc.).', 'basico', 197),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Realiza un curso de Planificación y Programación.', 'Realiza un curso de Planificación y Programación.', 'basico', 198),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Organiza un foro con personas especializadas en un tema.', 'Organiza un foro con personas especializadas en un tema.', 'opcional', 199),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Propone actividades donde se manifieste su liderazgo.', 'Propone actividades donde se manifieste su liderazgo.', 'opcional', 200),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Participa en la programación de actividades de las unidades menores.', 'Participa en la programación de actividades de las unidades menores.', 'opcional', 201),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Dirige una actividad artística', 'Dirige una actividad artística (teatro, canto, títeres).', 'opcional', 202),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Interviene en la planificación, dirección y desarrollo de un…', 'Interviene en la planificación, dirección y desarrollo de un servicio a su comunidad o escuela.', 'opcional', 203),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Toma un curso de computación o de idiomas.', 'Toma un curso de computación o de idiomas.', 'opcional', 204)
on conflict (orden) do update set
  area = excluded.area,
  area_orden = excluded.area_orden,
  subarea = excluded.subarea,
  subarea_orden = excluded.subarea_orden,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo;

-- RLS
alter table public.clan_actividades enable row level security;

drop policy if exists "clan_actividades_select_catalog" on public.clan_actividades;
create policy "clan_actividades_select_catalog"
on public.clan_actividades for select
to authenticated
using (
  public.is_admin()
  or public.current_rama() in ('manada', 'tropa', 'clan')
);

drop policy if exists "clan_actividades_admin_write" on public.clan_actividades;
create policy "clan_actividades_admin_write"
on public.clan_actividades for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

grant select, insert, update, delete on public.clan_actividades to authenticated;
revoke all on public.clan_actividades from anon;

drop trigger if exists clan_actividades_set_updated_at on public.clan_actividades;
create trigger clan_actividades_set_updated_at
before update on public.clan_actividades
for each row execute function public.set_updated_at();

comment on table public.clan_actividades is
  'Catálogo compartido de actividades del Clan. Cada etapa define cuotas.';

commit;

-- ===== 0010_clan_evidencias.sql =====
-- Bitácora — Evidencias, actividades personales y progreso de Clan
-- El catálogo de Clan es compartido. Cada evidencia se vincula a una etapa y a
-- una actividad del catálogo o a una actividad personal creada por el joven.

begin;

-- ============================================================
-- 1. Actividades personales
-- ============================================================

create table if not exists public.clan_actividades_personales (
  id uuid primary key default gen_random_uuid(),
  joven_id uuid not null references public.profiles (id) on delete cascade,
  etapa_id uuid not null references public.etapas (id) on delete cascade,
  nombre text not null check (length(btrim(nombre)) > 0),
  descripcion text not null check (length(btrim(descripcion)) > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index if not exists clan_personales_nombre_unique
  on public.clan_actividades_personales (joven_id, etapa_id, lower(nombre));

create index if not exists clan_personales_joven_etapa_idx
  on public.clan_actividades_personales (joven_id, etapa_id, created_at);

-- ============================================================
-- 2. Evidencias de Clan
-- ============================================================

alter table public.evidencias
  alter column prueba_id drop not null;

alter table public.evidencias
  add column if not exists clan_etapa_id uuid
    references public.etapas (id) on delete cascade,
  add column if not exists clan_actividad_id uuid
    references public.clan_actividades (id) on delete cascade,
  add column if not exists clan_personal_id uuid
    references public.clan_actividades_personales (id) on delete cascade;

alter table public.evidencias
  drop constraint if exists evidencias_referencia_check;

alter table public.evidencias
  add constraint evidencias_referencia_check check (
    num_nonnulls(prueba_id, clan_actividad_id, clan_personal_id) = 1
  );

alter table public.evidencias
  drop constraint if exists evidencias_clan_etapa_check;

alter table public.evidencias
  add constraint evidencias_clan_etapa_check check (
    (prueba_id is not null and clan_etapa_id is null)
    or (prueba_id is null and clan_etapa_id is not null)
  );

create index if not exists evidencias_clan_joven_etapa_idx
  on public.evidencias (joven_id, clan_etapa_id)
  where clan_etapa_id is not null;

create index if not exists evidencias_clan_actividad_idx
  on public.evidencias (clan_actividad_id)
  where clan_actividad_id is not null;

create index if not exists evidencias_clan_personal_idx
  on public.evidencias (clan_personal_id)
  where clan_personal_id is not null;

-- ============================================================
-- 3. Validaciones
-- ============================================================

create or replace function public.validar_evidencia()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_rol public.rol_usuario;
  v_rama public.rama_scout;
  v_activo boolean;
  v_etapa_rama public.rama_scout;
begin
  select p.rol, p.rama, p.activo
  into v_rol, v_rama, v_activo
  from public.profiles p
  where p.id = new.joven_id;

  if not found then
    raise exception 'El perfil del joven no existe';
  end if;

  if v_rol <> 'joven' then
    raise exception 'Solo los jóvenes pueden registrar evidencias';
  end if;

  if not v_activo then
    raise exception 'El perfil del joven está inactivo';
  end if;

  if new.prueba_id is not null then
    select e.rama
    into v_etapa_rama
    from public.pruebas pr
    join public.etapas e on e.id = pr.etapa_id
    where pr.id = new.prueba_id;

    if not found then
      raise exception 'La prueba no existe';
    end if;

    if v_etapa_rama not in ('manada', 'tropa', 'clan') then
      raise exception 'Esta rama no tiene Adelanto Progresivo';
    end if;

    if v_rama is null or v_rama <> v_etapa_rama then
      raise exception 'La prueba no pertenece a la rama del joven';
    end if;
  else
    if v_rama is distinct from 'clan' then
      raise exception 'La evidencia de Clan requiere un perfil de Clan';
    end if;

    select e.rama
    into v_etapa_rama
    from public.etapas e
    where e.id = new.clan_etapa_id;

    if not found or v_etapa_rama is distinct from 'clan' then
      raise exception 'La etapa de Clan no existe';
    end if;

    if new.clan_actividad_id is not null then
      if not exists (
        select 1
        from public.clan_actividades a
        where a.id = new.clan_actividad_id
      ) then
        raise exception 'La actividad de Clan no existe';
      end if;
    elsif new.clan_personal_id is not null then
      if not exists (
        select 1
        from public.clan_actividades_personales p
        where p.id = new.clan_personal_id
          and p.joven_id = new.joven_id
          and p.etapa_id = new.clan_etapa_id
      ) then
        raise exception 'La actividad personal no pertenece al joven o a la etapa';
      end if;
    else
      raise exception 'La evidencia debe tener una actividad';
    end if;
  end if;

  if auth.uid() is not null and auth.uid() <> new.joven_id then
    raise exception 'No puedes registrar evidencias para otro joven';
  end if;

  if tg_op = 'UPDATE' then
    if new.joven_id <> old.joven_id
       or new.prueba_id is distinct from old.prueba_id
       or new.clan_etapa_id is distinct from old.clan_etapa_id
       or new.clan_actividad_id is distinct from old.clan_actividad_id
       or new.clan_personal_id is distinct from old.clan_personal_id then
      raise exception 'No se puede mover una evidencia a otro joven o actividad';
    end if;
  end if;

  return new;
end;
$$;

create or replace function public.validar_clan_personal()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_rol public.rol_usuario;
  v_rama public.rama_scout;
  v_activo boolean;
  v_etapa_rama public.rama_scout;
begin
  select p.rol, p.rama, p.activo
  into v_rol, v_rama, v_activo
  from public.profiles p
  where p.id = new.joven_id;

  if not found then
    raise exception 'El perfil del joven no existe';
  end if;

  if v_rol <> 'joven' then
    raise exception 'Solo los jóvenes pueden crear actividades personales';
  end if;

  if not v_activo then
    raise exception 'El perfil del joven está inactivo';
  end if;

  if v_rama is distinct from 'clan' then
    raise exception 'La actividad personal requiere un perfil de Clan';
  end if;

  select e.rama
  into v_etapa_rama
  from public.etapas e
  where e.id = new.etapa_id;

  if not found or v_etapa_rama is distinct from 'clan' then
    raise exception 'La etapa de Clan no existe';
  end if;

  if auth.uid() is not null and auth.uid() <> new.joven_id then
    raise exception 'No puedes crear actividades para otro joven';
  end if;

  if tg_op = 'UPDATE' then
    if new.joven_id <> old.joven_id or new.etapa_id <> old.etapa_id then
      raise exception 'No se puede mover una actividad personal a otro joven o etapa';
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists clan_personales_set_updated_at
  on public.clan_actividades_personales;
create trigger clan_personales_set_updated_at
before update on public.clan_actividades_personales
for each row execute function public.set_updated_at();

drop trigger if exists clan_personales_validar
  on public.clan_actividades_personales;
create trigger clan_personales_validar
before insert or update on public.clan_actividades_personales
for each row execute function public.validar_clan_personal();

-- ============================================================
-- 4. RLS
-- ============================================================

alter table public.clan_actividades_personales enable row level security;

drop policy if exists "clan_personales_select_own_or_adulto"
  on public.clan_actividades_personales;
create policy "clan_personales_select_own_or_adulto"
on public.clan_actividades_personales for select
to authenticated
using (public.puede_ver_evidencia(joven_id));

drop policy if exists "clan_personales_insert_own"
  on public.clan_actividades_personales;
create policy "clan_personales_insert_own"
on public.clan_actividades_personales for insert
to authenticated
with check (
  joven_id = auth.uid()
  and public.is_joven()
);

drop policy if exists "clan_personales_update_own"
  on public.clan_actividades_personales;
create policy "clan_personales_update_own"
on public.clan_actividades_personales for update
to authenticated
using (joven_id = auth.uid())
with check (joven_id = auth.uid());

drop policy if exists "clan_personales_delete_own"
  on public.clan_actividades_personales;
create policy "clan_personales_delete_own"
on public.clan_actividades_personales for delete
to authenticated
using (joven_id = auth.uid());

grant select, insert, update, delete
  on public.clan_actividades_personales to authenticated;
revoke all on public.clan_actividades_personales from anon;

comment on table public.clan_actividades_personales is
  'Actividades creadas por el joven de Clan para las cuotas personales de su etapa.';

comment on column public.evidencias.clan_etapa_id is
  'Etapa de Clan a la que aplica la evidencia.';

commit;

-- ===== 0011_admin_audit.sql =====
-- Bitácora — Auditoría del backoffice
-- Registra altas, cambios sensibles y resets de contraseña.
-- Solo se inserta desde el servidor con service_role; RLS solo permite leer al admin.

begin;

create table if not exists public.admin_audit_log (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles (id) on delete set null,
  actor_email text,
  accion text not null check (length(btrim(accion)) > 0),
  entidad text not null check (length(btrim(entidad)) > 0),
  entidad_id text,
  detalle jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists admin_audit_log_created_idx
  on public.admin_audit_log (created_at desc);

create index if not exists admin_audit_log_actor_idx
  on public.admin_audit_log (actor_id);

alter table public.admin_audit_log enable row level security;

drop policy if exists "admin_audit_select_admin" on public.admin_audit_log;
create policy "admin_audit_select_admin"
on public.admin_audit_log for select
to authenticated
using (public.is_admin());

grant select on public.admin_audit_log to authenticated;
revoke all on public.admin_audit_log from anon;

comment on table public.admin_audit_log is
  'Registro de acciones del backoffice. Inserciones solo con service_role.';

commit;

-- ===== 0012_adulto_gestion_jovenes.sql =====
-- Bitácora — Gestión de jóvenes por parte del adulto
-- Permite al adulto activar/desactivar y asignar subgrupo a jóvenes de su rama.
-- El rol, la rama, el email y el estado de la propia cuenta siguen protegidos.

create or replace function public.proteger_campos_profile()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  -- Service role o procesos internos sin sesión pueden administrar todo.
  if auth.uid() is null or public.is_admin() then
    return new;
  end if;

  -- Un adulto puede gestionar jóvenes de su rama: nombres, subgrupo y estado.
  -- No puede cambiar el rol, la rama ni el email.
  if public.is_adulto()
     and old.rol = 'joven'
     and old.rama is not null
     and old.rama = public.current_rama()
     and new.rol = old.rol
     and new.rama is not distinct from old.rama
     and new.email is not distinct from old.email then
    return new;
  end if;

  if old.rol is distinct from new.rol
     or old.rama is distinct from new.rama
     or old.subgrupo_id is distinct from new.subgrupo_id
     or old.activo is distinct from new.activo
     or old.email is distinct from new.email then
    raise exception 'No tienes permiso para modificar rol, rama, subgrupo, estado o email';
  end if;

  return new;
end;
$$;

comment on function public.proteger_campos_profile() is
  'Protege rol, rama, email y estado. El adulto solo puede gestionar jóvenes de su rama.';

-- ===== 0013_catalogo_delete_guards.sql =====
-- Bitácora — Guardas de borrado del catálogo
-- Una etapa, prueba o actividad con evidencias no se puede eliminar.
-- Evita perder evidencias por un DELETE en cascada y deja archivos huérfanos.

begin;

-- Evidencias de Manada/Tropa.
alter table public.evidencias
  drop constraint if exists evidencias_prueba_id_fkey;
alter table public.evidencias
  add constraint evidencias_prueba_id_fkey
  foreign key (prueba_id) references public.pruebas (id) on delete restrict;

-- Evidencias de Clan.
alter table public.evidencias
  drop constraint if exists evidencias_clan_etapa_id_fkey;
alter table public.evidencias
  add constraint evidencias_clan_etapa_id_fkey
  foreign key (clan_etapa_id) references public.etapas (id) on delete restrict;

alter table public.evidencias
  drop constraint if exists evidencias_clan_actividad_id_fkey;
alter table public.evidencias
  add constraint evidencias_clan_actividad_id_fkey
  foreign key (clan_actividad_id) references public.clan_actividades (id) on delete restrict;

alter table public.evidencias
  drop constraint if exists evidencias_clan_personal_id_fkey;
alter table public.evidencias
  add constraint evidencias_clan_personal_id_fkey
  foreign key (clan_personal_id) references public.clan_actividades_personales (id) on delete restrict;

-- Las actividades personales tampoco deben desaparecer si ya tienen evidencia.
alter table public.clan_actividades_personales
  drop constraint if exists clan_actividades_personales_etapa_id_fkey;
alter table public.clan_actividades_personales
  add constraint clan_actividades_personales_etapa_id_fkey
  foreign key (etapa_id) references public.etapas (id) on delete restrict;

commit;

-- ===== 0014_self_signup_rama.sql =====
-- Bitácora — Registro autónomo con rama
-- El joven elige su rama al crear la cuenta y queda activo al confirmar el correo.
-- Si el registro no trae rama (por ejemplo, altas del backoffice), el perfil
-- sigue inactivo y sin rama hasta que un admin lo complete.

begin;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_email text;
  v_nombres text;
  v_apellidos text;
  v_rama_text text;
  v_rama public.rama_scout;
  v_activo boolean;
begin
  v_email := lower(coalesce(new.email, new.id::text || '@pendiente.local'));
  v_nombres := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'nombres', '')), '');
  v_apellidos := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'apellidos', '')), '');
  v_rama_text := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'rama', '')), '');

  if v_rama_text is not null then
    if v_rama_text not in ('manada', 'tropa', 'clan') then
      raise exception 'Rama inválida para el registro: %', v_rama_text;
    end if;
    v_rama := v_rama_text::public.rama_scout;
    v_activo := true;
  else
    v_rama := null;
    v_activo := false;
  end if;

  insert into public.profiles (
    id,
    nombres,
    apellidos,
    email,
    rol,
    rama,
    activo
  )
  values (
    new.id,
    coalesce(v_nombres, split_part(v_email, '@', 1)),
    coalesce(v_apellidos, ''),
    v_email,
    'joven',
    v_rama,
    v_activo
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

comment on function public.handle_new_user() is
  'Crea el perfil. Si el registro incluye una rama válida, el joven queda activo automáticamente.';

commit;

-- ===== 0015_admin_evidencias.sql =====
-- Bitácora — El admin puede leer evidencias de todas las ramas
-- Cambia la regla anterior: el admin ya no queda fuera de la galería.
-- Sigue sin poder crear, editar ni eliminar evidencias.

begin;

create or replace function public.puede_ver_evidencia(p_joven_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, auth
as $$
  select
    public.is_admin()
    or auth.uid() = p_joven_id
    or (
      public.current_rol() = 'adulto'
      and exists (
        select 1
        from public.profiles p
        where p.id = p_joven_id
          and p.rama = public.current_rama()
      )
    );
$$;

comment on function public.puede_ver_evidencia(uuid) is
  'Autor, adulto de la misma rama o admin. El admin solo lee.';

-- El bucket es privado: sin esta política el admin vería la fila pero no el archivo.
drop policy if exists "evidencias_media_select_own_or_adulto"
  on storage.objects;

create policy "evidencias_media_select_own_or_adulto"
on storage.objects for select
to authenticated
using (
  bucket_id = 'evidencias-media'
  and (
    (storage.foldername(name))[1] = auth.uid()::text
    or public.is_admin()
    or (
      public.is_adulto()
      and exists (
        select 1
        from public.profiles p
        where p.id::text = (storage.foldername(name))[1]
          and p.rama = public.current_rama()
      )
    )
  )
);

commit;

-- ===== 0016_indicadores_logro.sql =====
-- Bitácora — Indicadores de logro y avance del joven
-- Cada indicador se asigna a una etapa de Adelanto Progresivo de su unidad.
-- El joven marca los indicadores que va logrando; no hay aprobación.

begin;

create table if not exists public.indicadores_logro (
  id uuid primary key default gen_random_uuid(),
  etapa_id uuid not null references public.etapas (id) on delete cascade,
  rama public.rama_scout not null,
  area text not null check (length(btrim(area)) > 0),
  area_orden integer not null check (area_orden > 0),
  orden integer not null check (orden > 0),
  descripcion text not null check (length(btrim(descripcion)) > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint indicadores_logro_etapa_orden_unique unique (etapa_id, orden)
);

create index if not exists indicadores_logro_rama_etapa_idx
  on public.indicadores_logro (rama, etapa_id, area_orden, orden);

create table if not exists public.logros_joven (
  id uuid primary key default gen_random_uuid(),
  joven_id uuid not null references public.profiles (id) on delete cascade,
  indicador_id uuid not null references public.indicadores_logro (id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint logros_joven_unique unique (joven_id, indicador_id)
);

create index if not exists logros_joven_joven_idx
  on public.logros_joven (joven_id, created_at);

create or replace function public.validar_indicador_logro()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_etapa_rama public.rama_scout;
begin
  if new.rama not in ('manada', 'tropa', 'clan') then
    raise exception 'La rama del indicador no es válida';
  end if;

  select e.rama
  into v_etapa_rama
  from public.etapas e
  where e.id = new.etapa_id;

  if not found or v_etapa_rama is distinct from new.rama then
    raise exception 'La etapa del indicador no pertenece a la rama';
  end if;

  return new;
end;
$$;

create or replace function public.validar_logro_joven()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_rol public.rol_usuario;
  v_rama public.rama_scout;
  v_activo boolean;
  v_indicador_rama public.rama_scout;
begin
  select p.rol, p.rama, p.activo
  into v_rol, v_rama, v_activo
  from public.profiles p
  where p.id = new.joven_id;

  if not found then
    raise exception 'El perfil del joven no existe';
  end if;

  if v_rol <> 'joven' then
    raise exception 'Solo los jóvenes pueden registrar logros';
  end if;

  if not v_activo then
    raise exception 'El perfil del joven está inactivo';
  end if;

  select i.rama
  into v_indicador_rama
  from public.indicadores_logro i
  where i.id = new.indicador_id;

  if not found then
    raise exception 'El indicador no existe';
  end if;

  if v_rama is distinct from v_indicador_rama then
    raise exception 'El indicador no pertenece a la rama del joven';
  end if;

  if auth.uid() is not null and auth.uid() <> new.joven_id then
    raise exception 'No puedes registrar logros para otro joven';
  end if;

  return new;
end;
$$;

drop trigger if exists indicadores_logro_validar on public.indicadores_logro;
create trigger indicadores_logro_validar
before insert or update on public.indicadores_logro
for each row execute function public.validar_indicador_logro();

drop trigger if exists indicadores_logro_set_updated_at on public.indicadores_logro;
create trigger indicadores_logro_set_updated_at
before update on public.indicadores_logro
for each row execute function public.set_updated_at();

drop trigger if exists logros_joven_validar on public.logros_joven;
create trigger logros_joven_validar
before insert or update on public.logros_joven
for each row execute function public.validar_logro_joven();

alter table public.indicadores_logro enable row level security;
alter table public.logros_joven enable row level security;

drop policy if exists "indicadores_logro_select_catalog" on public.indicadores_logro;
create policy "indicadores_logro_select_catalog"
on public.indicadores_logro for select
to authenticated
using (
  public.is_admin()
  or public.current_rama() in ('manada', 'tropa', 'clan')
);

drop policy if exists "indicadores_logro_admin_write" on public.indicadores_logro;
create policy "indicadores_logro_admin_write"
on public.indicadores_logro for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

drop policy if exists "logros_joven_select_own_or_adulto" on public.logros_joven;
create policy "logros_joven_select_own_or_adulto"
on public.logros_joven for select
to authenticated
using (public.puede_ver_evidencia(joven_id));

drop policy if exists "logros_joven_insert_own" on public.logros_joven;
create policy "logros_joven_insert_own"
on public.logros_joven for insert
to authenticated
with check (
  joven_id = auth.uid()
  and public.is_joven()
);

drop policy if exists "logros_joven_delete_own" on public.logros_joven;
create policy "logros_joven_delete_own"
on public.logros_joven for delete
to authenticated
using (joven_id = auth.uid());

grant select, insert, update, delete on public.indicadores_logro to authenticated;
grant select, insert, delete on public.logros_joven to authenticated;
revoke all on public.indicadores_logro from anon;
revoke all on public.logros_joven from anon;

comment on table public.indicadores_logro is
  'Indicadores de logro de cada área, asignados a una etapa de Adelanto Progresivo.';
comment on table public.logros_joven is
  'Indicadores marcados como logrados por cada joven.';

commit;

-- ===== 0017_seed_indicadores_logro.sql =====
-- Bitácora — Seed de indicadores de logro
-- Generado por scripts/generate_logros_seed.py desde indicadores.md.
-- Los indicadores de cada área se reparten de forma rotativa entre las
-- etapas de la unidad para equilibrar la cantidad de objetivos.

begin;

-- manada: [31, 30, 31, 30, 31, 30] (total 183)
-- tropa: [24, 26, 26, 25] (total 101)
-- clan: [8, 7, 8, 8, 8] (total 39)

insert into public.indicadores_logro (
  etapa_id, rama, area, area_orden, orden, descripcion
)
select
  e.id,
  v.rama::public.rama_scout,
  v.area,
  v.area_orden,
  v.orden,
  v.descripcion
from (values
  ('manada', 1, 'Corporalidad', 1, 1, 'Cumple las tareas en la oportunidad en que se le pide.'),
  ('manada', 1, 'Corporalidad', 1, 2, 'Se da cuenta de los cambios en su organismo cuando hace un esfuerzo.'),
  ('manada', 1, 'Corporalidad', 1, 3, 'Identifica las destrezas que ha adquirido.'),
  ('manada', 1, 'Corporalidad', 1, 4, 'Se asegura de mantener en buenas condiciones el lugar donde ha realizado actividades.'),
  ('manada', 1, 'Corporalidad', 1, 5, 'Participa en actividades que le enseñen a mejorar la calidad de vida.'),
  ('manada', 1, 'Corporalidad', 1, 6, 'Utiliza su cuerpo y su mente, de forma que se siente satisfecho consigo mismo.'),
  ('manada', 1, 'Creatividad', 2, 7, 'Utiliza la creación a través de la mano para dar a conocer sus sentimientos.'),
  ('manada', 1, 'Creatividad', 2, 8, 'Acompaña de buena gana a sus padres y hermanos cuando van a eventos de organizaciones diferentes a los Scouts.'),
  ('manada', 1, 'Creatividad', 2, 9, 'Amplía las ideas de otros, complementándolas con las suyas.'),
  ('manada', 1, 'Creatividad', 2, 10, 'Estudia su entorno cuando realiza actividades en ambientes naturales, sin modificarlos o dañarlos'),
  ('manada', 1, 'Creatividad', 2, 11, 'Prepara ciertos alimentos para su familia.'),
  ('manada', 1, 'Carácter', 3, 12, 'Ofrece a sus padres su ayuda para las tareas derivadas de la vida familiar'),
  ('manada', 1, 'Carácter', 3, 13, 'Lista lo que le gusta y lo que no le gusta de sus resultados.'),
  ('manada', 1, 'Carácter', 3, 14, 'Demuestra que aplica los valores Scouts en sus actividades con su familia.'),
  ('manada', 1, 'Carácter', 3, 15, 'Identifica un error y trabaja para corregirlo.'),
  ('manada', 1, 'Carácter', 3, 16, 'Manifiesta su alegría cuando es llamado a colaborar.'),
  ('manada', 1, 'Afectividad', 4, 17, 'Plantea sus ideas francamente.'),
  ('manada', 1, 'Afectividad', 4, 18, 'Explica cómo se puede mantener la belleza de la naturaleza.'),
  ('manada', 1, 'Afectividad', 4, 19, 'Participa en la vida familiar demostrando amor por cada uno.'),
  ('manada', 1, 'Afectividad', 4, 20, 'Expresa sus pensamientos y acepta nuevas ideas'),
  ('manada', 1, 'Sociabilidad', 5, 21, 'Aplica la Ley de la Manada en su vida diaria.'),
  ('manada', 1, 'Sociabilidad', 5, 22, 'Contribuye al mantenimiento del equipo de la Unidad.'),
  ('manada', 1, 'Sociabilidad', 5, 23, 'Expresa ante varias personas, lo que deduce de su observación sobre las tareas de un artesano.'),
  ('manada', 1, 'Sociabilidad', 5, 24, 'Participa en actos conmemorativos patrios.'),
  ('manada', 1, 'Sociabilidad', 5, 25, 'Aplica en las actividades lo aprendido para hacer buen uso de los equipos.'),
  ('manada', 1, 'Sociabilidad', 5, 26, 'Se interesa en adquirir habilidades de acuerdo a su edad e intereses.'),
  ('manada', 1, 'Sociabilidad', 5, 27, 'Disfruta de compartir con personas de otras latitudes'),
  ('manada', 1, 'Espiritualidad', 6, 28, 'Reconoce los símbolos Patrios y les rinde honores.'),
  ('manada', 1, 'Espiritualidad', 6, 29, 'Reconoce las obligaciones que le impone su Fe y su Iglesia.'),
  ('manada', 1, 'Espiritualidad', 6, 30, 'Practica en su grupo de pares la igualdad de derechos y deberes.'),
  ('manada', 1, 'Espiritualidad', 6, 31, 'Participa en actividades con personas de otro género, que le permitan observar las características y valores particulares que los hacen destacarse.'),
  ('manada', 2, 'Corporalidad', 1, 1, 'Define para cual fecha desea tener una insignia y trabaja para obtenerla.'),
  ('manada', 2, 'Corporalidad', 1, 2, 'Elabora un horario para sus actividades diarias en época de estudios.'),
  ('manada', 2, 'Corporalidad', 1, 3, 'Disfruta de sus actividades.'),
  ('manada', 2, 'Corporalidad', 1, 4, 'Interviene en definir qué hacer y cuando hacerlo, para que junto a otros Lobatos y Lobeznas aprenda, estudie y ayude en su casa.'),
  ('manada', 2, 'Corporalidad', 1, 5, 'Practica actividades individuales y en grupo, de carácter físico y mental.'),
  ('manada', 2, 'Corporalidad', 1, 6, 'Cumple diariamente con acciones para mantenerse limpio.'),
  ('manada', 2, 'Creatividad', 2, 7, 'Divulga a otros pasajes de su vida familiar.'),
  ('manada', 2, 'Creatividad', 2, 8, 'Contribuye con otros en el orden y limpieza del local de la unidad/Grupo.'),
  ('manada', 2, 'Creatividad', 2, 9, 'Expresa gráficamente como debe vivir el hombre en su medio ambiente.'),
  ('manada', 2, 'Creatividad', 2, 10, 'Elabora objetos de su invención, para decorar su cuarto.'),
  ('manada', 2, 'Creatividad', 2, 11, 'Se integra a equipos de acción de su escuela.'),
  ('manada', 2, 'Carácter', 3, 12, 'Acepta las normas impuestas por los adultos para mejorar la calidad de vida.'),
  ('manada', 2, 'Carácter', 3, 13, 'Escucha a sus mayores cuando le dicen que debe por hacer mejor alguna cosa.'),
  ('manada', 2, 'Carácter', 3, 14, 'Describe con propiedad las instituciones de su comunidad, con las que está vinculado.'),
  ('manada', 2, 'Carácter', 3, 15, 'Da a conocer cuando ha terminado una tarea que se le ha asignado, para que otros aprendan como hacerlo.'),
  ('manada', 2, 'Carácter', 3, 16, 'Asume una tarea de orden dentro de su casa, y la cumple a cabalidad.'),
  ('manada', 2, 'Afectividad', 4, 17, 'Comparte con niños y niñas de su edad, que acaba de conocer, en un ambiente de amistad.'),
  ('manada', 2, 'Afectividad', 4, 18, 'Se quiere a sí mismo y descubre su propia capacidad para relacionarse con otros.'),
  ('manada', 2, 'Afectividad', 4, 19, 'Comparte con sus hermanos actividades y objetos, siendo cuidadoso.'),
  ('manada', 2, 'Afectividad', 4, 20, 'Conversa con sus familiares para saber qué piensan de su labor en la casa y cómo los beneficia.'),
  ('manada', 2, 'Sociabilidad', 5, 21, 'Reconoce los platos típicos de diferentes partes del país'),
  ('manada', 2, 'Sociabilidad', 5, 22, 'Muestra un comportamiento adecuado al viajar en transporte público.'),
  ('manada', 2, 'Sociabilidad', 5, 23, 'Conoce a miembros de su comunidad que son originarios de otros países.'),
  ('manada', 2, 'Sociabilidad', 5, 24, 'Discute con sus iguales en qué contribuyen al bienestar de las personas los trabajos de familiares.'),
  ('manada', 2, 'Sociabilidad', 5, 25, 'Se acerca a personas de la sociedad que contribuyen al bienestar colectivo para conocer su labor'),
  ('manada', 2, 'Sociabilidad', 5, 26, 'Pregunta a sus padres, maestros, como se efectúan las tareas que le han sido asignadas'),
  ('manada', 2, 'Sociabilidad', 5, 27, 'Reconoce en los adultos la experiencia que tienen.'),
  ('manada', 2, 'Espiritualidad', 6, 28, 'En juegos y representaciones comparte con todos sin distingo'),
  ('manada', 2, 'Espiritualidad', 6, 29, 'Conoce sus orígenes y las tradiciones de la familia.'),
  ('manada', 2, 'Espiritualidad', 6, 30, 'Busca dentro de sí las razones para su conducta y se esfuerza por cumplir con lo que es mejor para todos.'),
  ('manada', 3, 'Corporalidad', 1, 1, 'Usa la lectura como mecanismo para el descanso.'),
  ('manada', 3, 'Corporalidad', 1, 2, 'Disfruta las actividades de agilidad tanto física como mental.'),
  ('manada', 3, 'Corporalidad', 1, 3, 'Desarrolla acciones de higiene personal sin que se le solicite.'),
  ('manada', 3, 'Corporalidad', 1, 4, 'Utiliza diversas formas para lograr el descanso con la aprobación familiar.'),
  ('manada', 3, 'Corporalidad', 1, 5, 'Integra su creatividad mental y su destreza física para provecho de su entorno.'),
  ('manada', 3, 'Corporalidad', 1, 6, 'Mantiene limpio y en orden su espacio físico, según lo solicitado por sus padres, maestros y comunidad.'),
  ('manada', 3, 'Creatividad', 2, 7, 'Se esfuerza por no desperdiciar los materiales que utiliza'),
  ('manada', 3, 'Creatividad', 2, 8, 'Elabora un dibujo donde refleja su comunidad local.'),
  ('manada', 3, 'Creatividad', 2, 9, 'Se esfuerza por mejorar su labor en su casa.'),
  ('manada', 3, 'Creatividad', 2, 10, 'Aprovecha actividades fuera de su casa y del local Scout, para conocer la geografía, la gente, y el medio natural.'),
  ('manada', 3, 'Creatividad', 2, 11, 'Ayuda a los más jóvenes a prepararse para trabajar en el mantenimiento del local y equipo, en forma sistemática.'),
  ('manada', 3, 'Carácter', 3, 12, 'Identifica cuando una conducta está de acuerdo con los valores Scouts.'),
  ('manada', 3, 'Carácter', 3, 13, 'Sigue las sugerencias de sus mayores para mejorar su conducta.'),
  ('manada', 3, 'Carácter', 3, 14, 'Hace dibujos de su familia y se expone a sí mismo como parte de ella.'),
  ('manada', 3, 'Carácter', 3, 15, 'Da reconocimiento a sus pares, cuando otro niño se destaca ejecutando acciones diferentes a las que acostumbra.'),
  ('manada', 3, 'Carácter', 3, 16, 'Participa en la toma de decisiones para definir las habilidades que quiere aprender un tiempo libre.'),
  ('manada', 3, 'Carácter', 3, 17, 'Se plantea lo que desea hacer cuando se integra a un grupo de iguales y evalúa cómo lo ha hecho.'),
  ('manada', 3, 'Afectividad', 4, 18, 'Comparte con alegría el afecto de sus padres y hermanos.'),
  ('manada', 3, 'Afectividad', 4, 19, 'Elabora objetos que expresan sentimientos positivos ante el país.'),
  ('manada', 3, 'Afectividad', 4, 20, 'Describe las costumbres de grupos indígenas del país, de partes lejanas.'),
  ('manada', 3, 'Afectividad', 4, 21, 'Cuida animales y plantas a su alcance.'),
  ('manada', 3, 'Sociabilidad', 5, 22, 'Cuida el uso del material, de acuerdo con lo que se le pide.'),
  ('manada', 3, 'Sociabilidad', 5, 23, 'Obedece las instrucciones que le son dadas.'),
  ('manada', 3, 'Sociabilidad', 5, 24, 'Comprende la importancia de la paz entre los pueblos'),
  ('manada', 3, 'Sociabilidad', 5, 25, 'Acepta las normas de su casa, escuela y su Unidad.'),
  ('manada', 3, 'Sociabilidad', 5, 26, 'Se acerca a niños de su edad, para realizar juegos y otras actividades que le atraen.'),
  ('manada', 3, 'Sociabilidad', 5, 27, 'Observa con cuidado las normas que le son dadas cuando se le asigna una tarea.'),
  ('manada', 3, 'Sociabilidad', 5, 28, 'Participa a gusto en actividades con sus iguales de otras unidades'),
  ('manada', 3, 'Espiritualidad', 6, 29, 'Inventa relatos sobra la amistad entre el hombre y la naturaleza'),
  ('manada', 3, 'Espiritualidad', 6, 30, 'Se integra a diferentes grupos humanos conociendo los gustos de sus miembros'),
  ('manada', 3, 'Espiritualidad', 6, 31, 'Cuida a animales o plantas para que crezcan sanos.'),
  ('manada', 4, 'Corporalidad', 1, 1, 'Describe las diferencias que observa entre su organismo y el de otros.'),
  ('manada', 4, 'Corporalidad', 1, 2, 'Elabora objetos utilitarios escogidos libremente.'),
  ('manada', 4, 'Corporalidad', 1, 3, 'Cumple con una rutina de limpieza, después de jugar.'),
  ('manada', 4, 'Corporalidad', 1, 4, 'Utiliza sus cinco sentidos en su relación con su familia y escuela, pudiendo describirlos con propiedad.'),
  ('manada', 4, 'Corporalidad', 1, 5, 'Se integra a actividades familiares, escolares, Scouts, efectuadas en un ambiente natural y ayuda a los demás a tener mejor experiencia.'),
  ('manada', 4, 'Creatividad', 2, 6, 'Relata una vivencia, exponiendo los hechos en secuencia.'),
  ('manada', 4, 'Creatividad', 2, 7, 'Crea objetos que demuestran su interés en que no se maltrate el entorno.'),
  ('manada', 4, 'Creatividad', 2, 8, 'Crea historietas para explicar cómo resolver situaciones de su comunidad.'),
  ('manada', 4, 'Creatividad', 2, 9, 'Obtiene insignias libremente escogida y apoyado por sinodales de la comunidad.'),
  ('manada', 4, 'Creatividad', 2, 10, 'Entiende por qué se deben botar los desperdicios en lugares destinados a ello'),
  ('manada', 4, 'Carácter', 3, 11, 'Escoge el momento en que desea pasar las pruebas en la Manada.'),
  ('manada', 4, 'Carácter', 3, 12, 'Informa a sus mayores como va a realizar una tarea que se le asigna.'),
  ('manada', 4, 'Carácter', 3, 13, 'Participa con ideas cuando se analiza la conducta de los miembros de su Unidad.'),
  ('manada', 4, 'Carácter', 3, 14, 'Opina sobre su conducta ante normativas escolares y familiares.'),
  ('manada', 4, 'Carácter', 3, 15, 'Ofrece su ayuda en las actividades que realiza con habilidad.'),
  ('manada', 4, 'Carácter', 3, 16, 'Repite las tareas hasta que está satisfecho con su logro.'),
  ('manada', 4, 'Afectividad', 4, 17, 'Se observa a sí mismo y comprende que es único.'),
  ('manada', 4, 'Afectividad', 4, 18, 'Comparte sus éxitos con su familia y acepta sus fracasos como parte del crecimiento.'),
  ('manada', 4, 'Afectividad', 4, 19, 'Se relaciona con otras personas francamente (sin manipular).'),
  ('manada', 4, 'Afectividad', 4, 20, 'Expresa sus sentimientos libremente.'),
  ('manada', 4, 'Sociabilidad', 5, 21, 'Explica a otros como mejorar el medio ambiente de su comunidad'),
  ('manada', 4, 'Sociabilidad', 5, 22, 'Identifica las normas que debe cumplir para vivir en su barrio, edificio, calle'),
  ('manada', 4, 'Sociabilidad', 5, 23, 'Obedece las órdenes de sus padres y maestros.'),
  ('manada', 4, 'Sociabilidad', 5, 24, 'Comprende las razones de las normas que debe cumplir'),
  ('manada', 4, 'Sociabilidad', 5, 25, 'Conversa con sus padres sobre la importancia de cuidar las áreas verdes.'),
  ('manada', 4, 'Sociabilidad', 5, 26, 'Se esfuerza por mejorar sus tiempos y cantidad de trabajo.'),
  ('manada', 4, 'Sociabilidad', 5, 27, 'Expresa como su familia y él conviven en armonía con la naturaleza.'),
  ('manada', 4, 'Espiritualidad', 6, 28, 'Le interesa conocer la vida en la naturaleza.'),
  ('manada', 4, 'Espiritualidad', 6, 29, 'Ejemplifica la importancia de mantener el equilibrio ecológico entre los seres vivos.'),
  ('manada', 4, 'Espiritualidad', 6, 30, 'Vive en armonía con sus vecinos, se preocupa por ellos.'),
  ('manada', 5, 'Corporalidad', 1, 1, 'Pide a familiares y adultos Scouts la ayuda que requiere para adquirir habilidades y las practica.'),
  ('manada', 5, 'Corporalidad', 1, 2, 'Se esfuerza por aprender habilidades que requiere en excursiones y acantonamientos.'),
  ('manada', 5, 'Corporalidad', 1, 3, 'Asume la limpieza y el orden de áreas comunes en su casa.'),
  ('manada', 5, 'Corporalidad', 1, 4, 'Cumple las actividades que se le asignan, en el tiempo señalado, con la ayuda de otros'),
  ('manada', 5, 'Corporalidad', 1, 5, 'Aprende y disfruta de su relación con el medio natural, sin destruirlo.'),
  ('manada', 5, 'Creatividad', 2, 6, 'Participa en la invención colectiva de actividades para la Manada.'),
  ('manada', 5, 'Creatividad', 2, 7, 'Participa con gusto en actividades con sus iguales de otras Unidades.'),
  ('manada', 5, 'Creatividad', 2, 8, 'Describe manifestaciones culturales del país y sus protagonistas.'),
  ('manada', 5, 'Creatividad', 2, 9, 'Recurre a la verbalización para dar a conocer sus ideas de cómo resolver un problema de su edificio o calle.'),
  ('manada', 5, 'Creatividad', 2, 10, 'Se mantiene activo e integrado cuando acude a actividades de otras organizaciones de las cuales no es miembro frecuente.'),
  ('manada', 5, 'Carácter', 3, 11, 'Explica a los más nuevos qué quiere decir la Ley de la Manada.'),
  ('manada', 5, 'Carácter', 3, 12, 'Informa a los adultos scouts que lo acompañan, las pruebas y especialidades que quiere aprender'),
  ('manada', 5, 'Carácter', 3, 13, 'Pide participar en actividades nuevas.'),
  ('manada', 5, 'Carácter', 3, 14, 'Determina el conocimiento y las habilidades con las cuales quiere pasar a la siguiente Unidad.'),
  ('manada', 5, 'Carácter', 3, 15, 'Reconoce a sus pares cuando estos se destacan actuando con valores scouts'),
  ('manada', 5, 'Carácter', 3, 16, 'Participa en actos públicos donde demuestra lo que sabe hacer bien'),
  ('manada', 5, 'Afectividad', 4, 17, 'Realiza actividades de diversión cuidando no dañar animales y plantas'),
  ('manada', 5, 'Afectividad', 4, 18, 'Ejerce su capacidad de cambio a la vez que se siente tranquilo.'),
  ('manada', 5, 'Afectividad', 4, 19, 'Muestra afecto a los demás sin dejar de apreciarse a sí mismo.'),
  ('manada', 5, 'Afectividad', 4, 20, 'Piensa independientemente'),
  ('manada', 5, 'Sociabilidad', 5, 21, 'Muestra respeto por el país y las personas que en él habitan'),
  ('manada', 5, 'Sociabilidad', 5, 22, 'Se acerca a nuevos miembros de su Unidad y salón para entablar amistad.'),
  ('manada', 5, 'Sociabilidad', 5, 23, 'Cumple con las tareas que se le asignan'),
  ('manada', 5, 'Sociabilidad', 5, 24, 'Apoya a la Unidad en su trabajo, para el mantenimiento de local y equipo, sin requerir que se le ordene.'),
  ('manada', 5, 'Sociabilidad', 5, 25, 'Comparte con otros miembros de su Unidad, expresiones de cultura de otros países.'),
  ('manada', 5, 'Sociabilidad', 5, 26, 'Cuida los materiales que le entrega el Grupo, para hacer actividades.'),
  ('manada', 5, 'Sociabilidad', 5, 27, 'Utiliza los símbolos de la hermandad mundial y conoce su significado.'),
  ('manada', 5, 'Sociabilidad', 5, 28, 'Propone a su familia adoptar normas que le han dado resultado en otros medios.'),
  ('manada', 5, 'Espiritualidad', 6, 29, 'Se esfuerza por hacer bien las cosas.'),
  ('manada', 5, 'Espiritualidad', 6, 30, 'Da algunas ideas de cómo se puede hacer para restituir la vida en algún lugar.'),
  ('manada', 5, 'Espiritualidad', 6, 31, 'Descubre cualidades en otras personas.'),
  ('manada', 6, 'Corporalidad', 1, 1, 'Mantiene en su casa la clasificación de ciertos desperdicios sólidos.'),
  ('manada', 6, 'Corporalidad', 1, 2, 'Identifica elementos propios del lugar donde realiza las excursiones.'),
  ('manada', 6, 'Corporalidad', 1, 3, 'Elabora y lleva a cabo un cronograma de trabajo ante una tarea a ejecutar'),
  ('manada', 6, 'Corporalidad', 1, 4, 'Participa espontáneamente en actividades que requieren utilizar sus capacidades y explica lo hecho y el aporte que ha dado.'),
  ('manada', 6, 'Corporalidad', 1, 5, 'Describe cabalmente diferentes partes de su cuerpo y como ellas le permiten disfrutar la vida.'),
  ('manada', 6, 'Creatividad', 2, 6, 'Participa en la discusión de cómo mejorar una actividad ya efectuada en la Manada.'),
  ('manada', 6, 'Creatividad', 2, 7, 'Representa su comprensión de fechas importantes.'),
  ('manada', 6, 'Creatividad', 2, 8, 'Utiliza la representación gráfica para mostrar la labor que cumple en su casa en forma regular.'),
  ('manada', 6, 'Creatividad', 2, 9, 'Asume tareas específicas en la decoración y limpieza de su hogar.'),
  ('manada', 6, 'Creatividad', 2, 10, 'Describe cambios que ha visto en su edificio, barrio, que son buenos para su familia.'),
  ('manada', 6, 'Carácter', 3, 11, 'Explica la Ley y la Promesa refiriéndose a conductas válidas en la sociedad.'),
  ('manada', 6, 'Carácter', 3, 12, 'Describe que le gusta más de lo que hace y explica su utilidad.'),
  ('manada', 6, 'Carácter', 3, 13, 'Obedece las normas en juegos y vida al aire libre.'),
  ('manada', 6, 'Carácter', 3, 14, 'Elabora un conjunto de normas para hacer bien sus tareas en ella'),
  ('manada', 6, 'Carácter', 3, 15, 'Enuncia una cosa que desea hacer mejor y solicita ayuda para ello.'),
  ('manada', 6, 'Afectividad', 4, 16, 'Le interesa conocer a otros.'),
  ('manada', 6, 'Afectividad', 4, 17, 'Describe como le gustaría fuera su escuela, para aprender mejor.'),
  ('manada', 6, 'Afectividad', 4, 18, 'Disfruta actividades con niños y niñas de su edad, en un ambiente social.'),
  ('manada', 6, 'Afectividad', 4, 19, 'Obedece con disciplina y razonadamente'),
  ('manada', 6, 'Sociabilidad', 5, 20, 'Conversa con sus padres sobre las normas que se le piden cumpla, para saber el porqué de ellas.'),
  ('manada', 6, 'Sociabilidad', 5, 21, 'Expresa oralmente consejos que daría a un familiar para que hiciera un buen trabajo.'),
  ('manada', 6, 'Sociabilidad', 5, 22, 'Rehace de buen grado el trabajo cuando se le orienta a mejorar.'),
  ('manada', 6, 'Sociabilidad', 5, 23, 'Demuestra amistad a los miembros de otros grupos Scouts.'),
  ('manada', 6, 'Sociabilidad', 5, 24, 'Aplica las normas de conducta.'),
  ('manada', 6, 'Sociabilidad', 5, 25, 'Ayuda a personas no conocidas al hacer uso del transporte público.'),
  ('manada', 6, 'Sociabilidad', 5, 26, 'Reconoce a figuras de otros países que han hecho aportes a Venezuela'),
  ('manada', 6, 'Espiritualidad', 6, 27, 'Acepta el derecho de los demás a tener diferentes intereses.'),
  ('manada', 6, 'Espiritualidad', 6, 28, 'Explica cómo hacer feliz a Dios.'),
  ('manada', 6, 'Espiritualidad', 6, 29, 'Se muestra contento al participar en actividades con iguales de otras instituciones.'),
  ('manada', 6, 'Espiritualidad', 6, 30, 'Cumple los deberes que se derivan de su Fe según las costumbres de su Iglesia y respeta la de los demás.'),
  ('tropa', 1, 'Corporalidad', 1, 1, 'Elabora junto a los otros, el cronograma de trabajo del Consejo de Patrulla y vigila su cumplimiento.'),
  ('tropa', 1, 'Corporalidad', 1, 2, 'Elabora su horario de actividades, dando especial atención a las que contribuyen a su desarrollo'),
  ('tropa', 1, 'Corporalidad', 1, 3, 'Realiza actividades fuertes sin excederse'),
  ('tropa', 1, 'Corporalidad', 1, 4, 'Enseña a otros sus habilidades para vivir al aire libre'),
  ('tropa', 1, 'Corporalidad', 1, 5, 'Describe lo que quiere lograr en la vida y cómo lo está logrando.'),
  ('tropa', 1, 'Creatividad', 2, 6, 'Elabora reportes sobre sus aprendizajes sobre la conservación del entorno y los da a conocer a otros.'),
  ('tropa', 1, 'Creatividad', 2, 7, 'Asume nuevas tareas en su patrulla una vez que domina y ejerce con propiedad las anteriores.'),
  ('tropa', 1, 'Creatividad', 2, 8, 'Participa activamente en el Consejo de Patrulla asumiendo una tarea concreta.'),
  ('tropa', 1, 'Carácter', 3, 9, 'Acepta las decisiones de la Patrulla cuando están de acuerdo con los valores Scouts.'),
  ('tropa', 1, 'Carácter', 3, 10, 'Solicita a sus mayores, opinión sobre sus logros y medios para perfeccionarlas.'),
  ('tropa', 1, 'Carácter', 3, 11, 'Evita comprometerse con responsabilidades para las cuales no posee las habilidades necesarias.'),
  ('tropa', 1, 'Afectividad', 4, 12, 'Se involucra en proyectos conservacionistas organizados por la Unidad.'),
  ('tropa', 1, 'Afectividad', 4, 13, 'Acepta la autoridad de sus padres basada en su experiencia y en el amor.'),
  ('tropa', 1, 'Afectividad', 4, 14, 'Ve en sí mismo fuentes de su propio valor.'),
  ('tropa', 1, 'Sociabilidad', 5, 15, 'Solicita la ayuda de personas ajenas al Grupo para aprender habilidades, que requieran a un experto.'),
  ('tropa', 1, 'Sociabilidad', 5, 16, 'Pone en práctica lo que aprende para hacer buen uso de los materiales que utiliza en su casa y en la escuela.'),
  ('tropa', 1, 'Sociabilidad', 5, 17, 'Identifica lo que la sociedad le da para su beneficio'),
  ('tropa', 1, 'Sociabilidad', 5, 18, 'Acepta la dirección de personas más experimentadas, cuando asume tareas nuevas.'),
  ('tropa', 1, 'Sociabilidad', 5, 19, 'Promueve la participación de su Patrulla en las actividades Institucionales.'),
  ('tropa', 1, 'Sociabilidad', 5, 20, 'Participa en actividades destinadas a mejorar el entorno, con Patrullas de otros Grupos.'),
  ('tropa', 1, 'Sociabilidad', 5, 21, 'Explica normas o costumbres del país, que identifican a sus habitantes'),
  ('tropa', 1, 'Espiritualidad', 6, 22, 'Demuestra por qué un medio ambiente perdió las condiciones para albergar vida.'),
  ('tropa', 1, 'Espiritualidad', 6, 23, 'Cumple con sus responsabilidades en la Patrulla, para que los demás sean felices.'),
  ('tropa', 1, 'Espiritualidad', 6, 24, 'Comprende las conmemoraciones de fechas patrias, al conocer las razones y logros del evento.'),
  ('tropa', 2, 'Corporalidad', 1, 1, 'Programa junto a sus padres el uso de su tiempo libre.'),
  ('tropa', 2, 'Corporalidad', 1, 2, 'Explica los cambios orgánicos que observa en quienes son mayores que él o ella.'),
  ('tropa', 2, 'Corporalidad', 1, 3, 'Se vincula a grupos para realizar las actividades de su interés.'),
  ('tropa', 2, 'Corporalidad', 1, 4, 'Mantiene orden y limpieza en el campamento.'),
  ('tropa', 2, 'Corporalidad', 1, 5, 'Periódicamente, limpia a profundidad su cuarto y otras áreas de su casa.'),
  ('tropa', 2, 'Creatividad', 2, 6, 'Resuelve problemas de ingenio.'),
  ('tropa', 2, 'Creatividad', 2, 7, 'Realiza actividades con sus iguales, para conocer nuevos lugares y explorarlos.'),
  ('tropa', 2, 'Creatividad', 2, 8, 'Trabaja solo y en Patrulla para adquirir habilidades y conocimientos nuevos.'),
  ('tropa', 2, 'Creatividad', 2, 9, 'Escoge su participación en un servicio, tomando en cuenta sus intereses y los demás miembros de la Patrulla.'),
  ('tropa', 2, 'Carácter', 3, 10, 'Razona sus respuestas.'),
  ('tropa', 2, 'Carácter', 3, 11, 'Se propone alcanzar algo definiendo cuan bien lo quiere hacer.'),
  ('tropa', 2, 'Carácter', 3, 12, 'Acepta los comentarios positivos que los demás hagan de sí, de una manera constructiva.'),
  ('tropa', 2, 'Afectividad', 4, 13, 'Acepta su realidad y es feliz en ella.'),
  ('tropa', 2, 'Afectividad', 4, 14, 'Comprende que su futuro está fuera de su casa actual y con el amor de los suyos.'),
  ('tropa', 2, 'Afectividad', 4, 15, 'Diseña actividades con sus iguales para preservar la naturaleza'),
  ('tropa', 2, 'Sociabilidad', 5, 16, 'Ayuda a la patrulla a evaluar cómo es la conducta de sus integrantes y propone correctivos.'),
  ('tropa', 2, 'Sociabilidad', 5, 17, 'Acude a sus mayores cuando considera que se ha violado un derecho de alguien cercano.'),
  ('tropa', 2, 'Sociabilidad', 5, 18, 'Identifica por lo menos una labor productiva de su interés e investiga oportunidades en su entorno.'),
  ('tropa', 2, 'Sociabilidad', 5, 19, 'Conoce sus habilidades y las que quisiera tener'),
  ('tropa', 2, 'Sociabilidad', 5, 20, 'Conoce el aporte de figuras venezolanas a otros países del continente'),
  ('tropa', 2, 'Sociabilidad', 5, 21, 'Identifica normas concretas de convivencia con animales y plantas que no están en cautiverio.'),
  ('tropa', 2, 'Sociabilidad', 5, 22, 'Propone y discute con su Patrulla las normas que deben regir sus tareas dentro de ella'),
  ('tropa', 2, 'Espiritualidad', 6, 23, 'Se alegra de formar parte de un grupo y se comporta con camaradería.'),
  ('tropa', 2, 'Espiritualidad', 6, 24, 'Demuestra que se esfuerza por dar un paso más, por acercarse a quienes no se le acercan'),
  ('tropa', 2, 'Espiritualidad', 6, 25, 'Reconoce en su medio a personajes que se entregan al servicio de los demás, e identifica sus cualidades'),
  ('tropa', 2, 'Espiritualidad', 6, 26, 'Se esfuerza en mejorar sus habilidades.'),
  ('tropa', 3, 'Corporalidad', 1, 1, 'Utiliza la conversación con otros como medio para descansar.'),
  ('tropa', 3, 'Corporalidad', 1, 2, 'Identifica los cambios que suceden en su organismo producto de su desarrollo, y las diferencias con los de otro sexo'),
  ('tropa', 3, 'Corporalidad', 1, 3, 'Cumple un horario de estudios que le permite cumplir con lo que se le pide.'),
  ('tropa', 3, 'Corporalidad', 1, 4, 'Se plantea cómo quiere ser y actúa para lograrlo.'),
  ('tropa', 3, 'Corporalidad', 1, 5, 'Incluye en sus actividades diarias la limpieza y el orden de sus objetos.'),
  ('tropa', 3, 'Creatividad', 2, 6, 'Aporta ideas propias a las actividades de Patrulla, razonando su escogencia.'),
  ('tropa', 3, 'Creatividad', 2, 7, 'Utiliza medios no verbales para divulgar su punto de vista.'),
  ('tropa', 3, 'Creatividad', 2, 8, 'Diseña actividades para acercarse a otras nacionalidades y las disfruta.'),
  ('tropa', 3, 'Carácter', 3, 9, 'Demuestra en sus actos lealtad y veracidad.'),
  ('tropa', 3, 'Carácter', 3, 10, 'Evalúa sus acciones en relación con las normas que ha ayudado a definir.'),
  ('tropa', 3, 'Carácter', 3, 11, 'Toma decisiones para mejorar una tarea que ha realizado.'),
  ('tropa', 3, 'Carácter', 3, 12, 'Identifica tanto las cosas buenas que ha hecho, como las que debe mejorar.'),
  ('tropa', 3, 'Afectividad', 4, 13, 'Se acerca a los demás sin temor a ideas nuevas y sin timidez.'),
  ('tropa', 3, 'Afectividad', 4, 14, 'Lee para buscar su desarrollo personal'),
  ('tropa', 3, 'Afectividad', 4, 15, 'Practica expresiones de afecto.'),
  ('tropa', 3, 'Sociabilidad', 5, 16, 'Hace esfuerzos por ser ejemplo de la conducta que se acuerde en su equipo de iguales.'),
  ('tropa', 3, 'Sociabilidad', 5, 17, 'Comparte con otros jóvenes de su edad, en forma grata, aún sin ser amigos.'),
  ('tropa', 3, 'Sociabilidad', 5, 18, 'Utiliza con cuidado los recursos del medio que debe utilizar en su escuela.'),
  ('tropa', 3, 'Sociabilidad', 5, 19, 'Identifica cuales tareas puede asumir con mínima preparación sin que se corran riesgos.'),
  ('tropa', 3, 'Sociabilidad', 5, 20, 'Respeta las opiniones diferentes a la suya y busca puntos de encuentro.'),
  ('tropa', 3, 'Sociabilidad', 5, 21, 'Reconoce las manifestaciones culturales de su región, en aspectos como canto, danza, artesanía.'),
  ('tropa', 3, 'Sociabilidad', 5, 22, 'Se prepara junto a su Patrulla para participar en actividades conservacionistas.'),
  ('tropa', 3, 'Espiritualidad', 6, 23, 'Explica como su comportamiento conservacionista lo ayuda a mejorar la calidad de vida de su familia.'),
  ('tropa', 3, 'Espiritualidad', 6, 24, 'Participa en el Consejo de Patrulla, llegando a acuerdos sobre cómo conducirse'),
  ('tropa', 3, 'Espiritualidad', 6, 25, 'Comprende la importancia del respeto por la Vida'),
  ('tropa', 3, 'Espiritualidad', 6, 26, 'Tiene una visión positiva del país y con gran potencial.'),
  ('tropa', 4, 'Corporalidad', 1, 1, 'Determina la alimentación que requiere según su edad y actividad.'),
  ('tropa', 4, 'Corporalidad', 1, 2, 'Invierte por lo menos 8 horas de sueño para descansar.'),
  ('tropa', 4, 'Corporalidad', 1, 3, 'Se prepara en la ciudad para los eventos al aire libre.'),
  ('tropa', 4, 'Corporalidad', 1, 4, 'Participa junto a sus mayores en la elaboración de la lista de alimentos y en la compra de los mismos.'),
  ('tropa', 4, 'Corporalidad', 1, 5, 'Participa en actividades de la Unidad para restituir el orden y la limpieza de los locales que utiliza.'),
  ('tropa', 4, 'Creatividad', 2, 6, 'Crea objetos que son útiles en la vida al aire libre, para tener bienestar.'),
  ('tropa', 4, 'Creatividad', 2, 7, 'Contribuye con otros en la mejora de su habitación y hogar.'),
  ('tropa', 4, 'Creatividad', 2, 8, 'Comparte con otros miembros de su Patrulla una labor determinada.'),
  ('tropa', 4, 'Carácter', 3, 9, 'Asume una tarea específica en su Patrulla y la lleva a cabo en forma constante y cada vez mejor.'),
  ('tropa', 4, 'Carácter', 3, 10, 'Elabora un horario para adquirir habilidades y lo lleva a cabo junto con otros miembros de la Unidad.'),
  ('tropa', 4, 'Carácter', 3, 11, 'Asume funciones para las cuales se ha preparado.'),
  ('tropa', 4, 'Carácter', 3, 12, 'Mantiene al día el control de su progreso personal, en aquello que le gusta.'),
  ('tropa', 4, 'Afectividad', 4, 13, 'Identifica los cambios en su desarrollo sexual y los acepta con tranquilidad.'),
  ('tropa', 4, 'Afectividad', 4, 14, 'Descubre que el amor es la base de las relaciones humanas y centro de su felicidad.'),
  ('tropa', 4, 'Afectividad', 4, 15, 'Escoge lo que quiere leer.'),
  ('tropa', 4, 'Sociabilidad', 5, 16, 'Comparte con sus iguales las vivencias en otras partes del país.'),
  ('tropa', 4, 'Sociabilidad', 5, 17, 'Junto con sus iguales adopta el cuidado de un ser vivo de su comunidad.'),
  ('tropa', 4, 'Sociabilidad', 5, 18, 'Hace buen uso de las áreas comunes y de los parques públicos.'),
  ('tropa', 4, 'Sociabilidad', 5, 19, 'Se fija niveles de excelencia al aprender nuevas destrezas.'),
  ('tropa', 4, 'Sociabilidad', 5, 20, 'Asume las tareas y deberes que se derivan de su vinculación a la Patrulla.'),
  ('tropa', 4, 'Sociabilidad', 5, 21, 'Practica algunas manifestaciones de cultura de su región.'),
  ('tropa', 4, 'Sociabilidad', 5, 22, 'Cumple las normas básicas para la convivencia armónica con su medio social.'),
  ('tropa', 4, 'Espiritualidad', 6, 23, 'Acepta que cada persona es única, identifica las virtudes de cada quien.'),
  ('tropa', 4, 'Espiritualidad', 6, 24, 'Hace de su medio un lugar que refleje la obra de Dios.'),
  ('tropa', 4, 'Espiritualidad', 6, 25, 'Compara sus principios religiosos con los Valores Scouts.'),
  ('clan', 1, 'Corporalidad', 1, 1, 'Administra el tiempo equilibradamente entre sus diversas obligaciones, practicando además formas apropiadas de descanso.'),
  ('clan', 1, 'Creatividad', 2, 2, 'Conoce y aplica diversas formas de asociación y organización para desempeñar actividades productivas.'),
  ('clan', 1, 'Carácter', 3, 3, 'Asume la vida como un proceso constante de perfectibilidad, asumiendo la responsabilidad que tiene para que se dé y para que se alcance sus logros.'),
  ('clan', 1, 'Afectividad', 4, 4, 'Demuestra conducta asertiva y una actitud afectuosa hacia las demás personas, sin inhibiciones y sin perjuicio de la propia persona.'),
  ('clan', 1, 'Afectividad', 4, 5, 'Mantiene un estado interior de libertad, equilibrio y madurez emocional'),
  ('clan', 1, 'Sociabilidad', 5, 6, 'Vive y convive críticamente con las normas y valores que constituyen la nación, asumiendo un papel activo y constructivo ante los cambios que requerirá.'),
  ('clan', 1, 'Sociabilidad', 5, 7, 'Promueve la cooperación internacional, la hermandad mundial y el encuentro de los pueblos luchando por la comprensión y la paz.'),
  ('clan', 1, 'Espiritualidad', 6, 8, 'Dialoga con todas las personas, cualquiera sea su credo, raza o clase social, buscando establecer vínculos de comunicación entre los hombres, y un acercamiento conjunto a la verdad'),
  ('clan', 2, 'Corporalidad', 1, 1, 'Conoce su organismo, lo conserva armónicamente en buen estado y desarrolla sus posibilidades físicas, mentales y sociales.'),
  ('clan', 2, 'Creatividad', 2, 2, 'Actúa con agilidad mental ante las situaciones más diversas, desarrollando su capacidad de pensar, innovar y aventurar.'),
  ('clan', 2, 'Carácter', 3, 3, 'Identifica sus posibilidades y limitaciones, aceptándose con capacidad de autocrítica y manteniendo a la vez una buena imagen de sí mismo.'),
  ('clan', 2, 'Afectividad', 4, 4, 'Se integra a grupos, asociaciones u organizaciones para el desempeño de actividades productivas, de servicio o de aporte.'),
  ('clan', 2, 'Sociabilidad', 5, 5, 'Participa en la mejora del medio ambiente cuando las circunstancias lo requieran, para restituir las condiciones para la vida de los seres propios de ese lugar o de aquellos que se haya determinado adaptar, a fin de mejorar la calidad de vida y la preservación de la naturaleza.'),
  ('clan', 2, 'Sociabilidad', 5, 6, 'Acepta la autoridad y respeta la disciplina que de ella se desprende.'),
  ('clan', 2, 'Espiritualidad', 6, 7, 'Practica la aceptación e igualdad sin distinción de género y aprecia como esta conducta mejora su vida'),
  ('clan', 3, 'Corporalidad', 1, 1, 'Crea formas de mejorar su estado físico y la de sus compañeros tomando en cuenta las limitaciones de cada individuo'),
  ('clan', 3, 'Creatividad', 2, 2, 'Analiza diferentes tipos de trabajo que están presentes en su entorno, determinando cómo cada uno de ellos contribuye a la sociedad, las normas que lo rigen, y cómo responden a sus propios intereses.'),
  ('clan', 3, 'Carácter', 3, 3, 'Actúa de manera consecuente con los valores que inspiran la Ley y la Promesa Scouts, y construye su proyecto de vida en base a dichos valores.'),
  ('clan', 3, 'Carácter', 3, 4, 'Asume la responsabilidad de su propia formación'),
  ('clan', 3, 'Afectividad', 4, 5, 'Se integra a relaciones sociales y construye su felicidad personal en el amor.'),
  ('clan', 3, 'Sociabilidad', 5, 6, 'Genera acciones que permiten utilizar adecuadamente los recursos del país (renovables o no) para el bienestar colectivo e individual, sin perjuicio el uno del otro.'),
  ('clan', 3, 'Sociabilidad', 5, 7, 'Actúa de acuerdo con las normas éticas y de buena costumbre, que da la sociedad.'),
  ('clan', 3, 'Espiritualidad', 6, 8, 'Identifica en la naturaleza, en el hombre y en sí mismo, la presencia de Dios.'),
  ('clan', 4, 'Corporalidad', 1, 1, 'Participa en actividades deportivas y recreativas en un medio ambiente natural, conviviendo armónicamente con ese ambiente.'),
  ('clan', 4, 'Creatividad', 2, 2, 'Expone lo que piensa y siente a través de los distintos medios de expresión, creando en los ambientes donde actúe, espacios gratos que faciliten el encuentro y el entendimiento entre las personas.'),
  ('clan', 4, 'Carácter', 3, 3, 'Demuestra sus capacidades personales para desempeñar cualquier labor que asume, en forma responsable, en su equipo, y con deseos de búsqueda constante del perfeccionamiento'),
  ('clan', 4, 'Carácter', 3, 4, 'Busca medios para conocer más profundamente a su país, demostrando orgullo por los logros alcanzados por éste.'),
  ('clan', 4, 'Afectividad', 4, 5, 'Conoce, acepta y respeta su sexualidad y la de las personas de otro sexo como expresión de amor.'),
  ('clan', 4, 'Afectividad', 4, 6, 'Reconoce la familia como base de la sociedad, convirtiendo la suya en una comunidad de amor conyugal, filial y fraterno.'),
  ('clan', 4, 'Sociabilidad', 5, 7, 'Coopera en la adaptación de los espacios en los que participa y donde ejecuta actividades'),
  ('clan', 4, 'Espiritualidad', 6, 8, 'Convive armónicamente con el medio considerando que este aspecto es importante para su propia preservación y de las demás especies, propias o no del lugar.'),
  ('clan', 5, 'Corporalidad', 1, 1, 'Valora y mantiene una imagen adecuada de sí mismo, y cuida la higiene personal y la de su entorno.'),
  ('clan', 5, 'Creatividad', 2, 2, 'Reconoce y analiza los eventos y conmemoraciones de carácter local, regional y/o nacional, que persiguen resaltar el acervo cultural, la historia, los personajes, importantes y la geografía del país.'),
  ('clan', 5, 'Carácter', 3, 3, 'Mantiene autenticidad al demostrar coherencia entre su pensamiento, su expresión verbal y el resultado de su acción creadora.'),
  ('clan', 5, 'Afectividad', 4, 4, 'Demuestra orgullo de ser venezolano, a través de adoptar las normas y costumbres que identifican a la comunidad nacional, y conociendo las instituciones que la forman, a la vez que acepta las demás nacionalidades y costumbres'),
  ('clan', 5, 'Afectividad', 4, 5, 'Adapta sus actividades para que todos puedan participar y sentirse bien con lo que hacen.'),
  ('clan', 5, 'Sociabilidad', 5, 6, 'Utiliza adecuadamente los recursos que le provee el entorno para el logro de su bienestar y/o el de otros, plantas, y con la mínima modificación del ambiente de estos, vigilando la preservación de la vida de animales y plantas.'),
  ('clan', 5, 'Sociabilidad', 5, 7, 'Participa activamente en labores requeridas en la comunidad local, regional o nacional, para mejorar la productividad y bienestar colectivos, que estén ajustadas a las normas sociales y éticas, y los valores que le son propios'),
  ('clan', 5, 'Espiritualidad', 6, 8, 'Integra sus principios religiosos a su conducta cotidiana, estableciendo coherencia entre su Fe, su vida personal y su participación social')
) as v(rama, etapa_orden, area, area_orden, orden, descripcion)
join public.etapas e
  on e.rama = v.rama::public.rama_scout
 and e.orden = v.etapa_orden
on conflict (etapa_id, orden) do update set
  rama = excluded.rama,
  area = excluded.area,
  area_orden = excluded.area_orden,
  descripcion = excluded.descripcion;

commit;

-- ===== 0018_comunidad_etapas.sql =====
-- Bitácora — Etapas de Comunidad y acceso a sus indicadores
-- Comunidad usa cuatro etapas de Adelanto Progresivo:
-- Peregrino, Precursor, Viajero y Caminante Visionario.
-- Trabaja con indicadores de logro, no con pruebas.

begin;

alter table public.etapas
  drop constraint if exists etapas_solo_catalogo_check;

alter table public.etapas
  add constraint etapas_solo_catalogo_check
  check (rama in ('manada', 'tropa', 'comunidad', 'clan'));

create or replace function public.validar_indicador_logro()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_etapa_rama public.rama_scout;
begin
  if new.rama not in ('manada', 'tropa', 'comunidad', 'clan') then
    raise exception 'La rama del indicador no es válida';
  end if;

  select e.rama
  into v_etapa_rama
  from public.etapas e
  where e.id = new.etapa_id;

  if not found or v_etapa_rama is distinct from new.rama then
    raise exception 'La etapa del indicador no pertenece a la rama';
  end if;

  return new;
end;
$$;

-- Se eliminan las etapas antiguas de Comunidad y sus indicadores para
-- redistribuir el catálogo entre las cuatro etapas nuevas.
delete from public.indicadores_logro where rama = 'comunidad';
delete from public.etapas where rama = 'comunidad';

insert into public.etapas (
  rama,
  codigo,
  nombre,
  descripcion,
  orden,
  es_maxima_insignia,
  insignia_asset,
  basicos_requeridos,
  opcionales_requeridos,
  personales_requeridos
)
values
  (
    'comunidad',
    'comunidad_peregrino',
    'Peregrino',
    'Etapa de Comunidad. Se trabaja con los indicadores de logro.',
    1,
    false,
    null,
    0,
    0,
    0
  ),
  (
    'comunidad',
    'comunidad_precursor',
    'Precursor',
    'Etapa de Comunidad. Se trabaja con los indicadores de logro.',
    2,
    false,
    null,
    0,
    0,
    0
  ),
  (
    'comunidad',
    'comunidad_viajero',
    'Viajero',
    'Etapa de Comunidad. Se trabaja con los indicadores de logro.',
    3,
    false,
    null,
    0,
    0,
    0
  ),
  (
    'comunidad',
    'comunidad_caminante_visionario',
    'Caminante Visionario',
    'Máxima insignia de Comunidad. Se trabaja con los indicadores de logro.',
    4,
    true,
    null,
    0,
    0,
    0
  )
on conflict (rama, codigo) do update set
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  orden = excluded.orden,
  es_maxima_insignia = excluded.es_maxima_insignia;

-- Lectura del catálogo entre unidades.
drop policy if exists "etapas_select_catalog_ramas" on public.etapas;
create policy "etapas_select_catalog_ramas"
on public.etapas for select
to authenticated
using (
  public.is_admin()
  or public.current_rama() in ('manada', 'tropa', 'comunidad', 'clan')
);

drop policy if exists "pruebas_select_catalog_ramas" on public.pruebas;
create policy "pruebas_select_catalog_ramas"
on public.pruebas for select
to authenticated
using (
  public.is_admin()
  or public.current_rama() in ('manada', 'tropa', 'comunidad', 'clan')
);

drop policy if exists "clan_actividades_select_catalog" on public.clan_actividades;
create policy "clan_actividades_select_catalog"
on public.clan_actividades for select
to authenticated
using (
  public.is_admin()
  or public.current_rama() in ('manada', 'tropa', 'comunidad', 'clan')
);

drop policy if exists "indicadores_logro_select_catalog" on public.indicadores_logro;
create policy "indicadores_logro_select_catalog"
on public.indicadores_logro for select
to authenticated
using (
  public.is_admin()
  or public.current_rama() in ('manada', 'tropa', 'comunidad', 'clan')
);

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_email text;
  v_nombres text;
  v_apellidos text;
  v_rama_text text;
  v_rama public.rama_scout;
  v_activo boolean;
begin
  v_email := lower(coalesce(new.email, new.id::text || '@pendiente.local'));
  v_nombres := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'nombres', '')), '');
  v_apellidos := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'apellidos', '')), '');
  v_rama_text := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'rama', '')), '');

  if v_rama_text is not null then
    if v_rama_text not in ('manada', 'tropa', 'comunidad', 'clan') then
      raise exception 'Rama inválida para el registro: %', v_rama_text;
    end if;
    v_rama := v_rama_text::public.rama_scout;
    v_activo := true;
  else
    v_rama := null;
    v_activo := false;
  end if;

  insert into public.profiles (
    id,
    nombres,
    apellidos,
    email,
    rol,
    rama,
    activo
  )
  values (
    new.id,
    coalesce(v_nombres, split_part(v_email, '@', 1)),
    coalesce(v_apellidos, ''),
    v_email,
    'joven',
    v_rama,
    v_activo
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

comment on function public.handle_new_user() is
  'Crea el perfil. Si el registro incluye una rama válida, el joven queda activo automáticamente.';

comment on table public.etapas is
  'Etapas de Adelanto Progresivo. Incluye Manada, Tropa, Comunidad y Clan.';

commit;

-- ===== 0019_seed_comunidad_logros.sql =====
-- Bitácora — Seed de indicadores de logro
-- Generado por scripts/generate_logros_seed.py desde indicadores.md.
-- Los indicadores de cada área se reparten de forma rotativa entre las
-- etapas de la unidad para equilibrar la cantidad de objetivos.

begin;

-- comunidad: [50, 49, 50, 49] (total 198)

insert into public.indicadores_logro (
  etapa_id, rama, area, area_orden, orden, descripcion
)
select
  e.id,
  v.rama::public.rama_scout,
  v.area,
  v.area_orden,
  v.orden,
  v.descripcion
from (values
  ('comunidad', 1, 'Corporalidad', 1, 1, 'Ejecuta un programa de sus actividades de una semana, para cumplir con los diferentes roles que ejerce (familia, Scouts, estudios/ trabajo).'),
  ('comunidad', 1, 'Corporalidad', 1, 2, 'Expresa su sexualidad en actividades sociales de forma de mantener buena autoestima y respetando la individualidad de quienes le rodean.'),
  ('comunidad', 1, 'Corporalidad', 1, 3, 'Acude con frecuencia al aire libre para efectuar actividades deportivas o recreativas y disfruta su relación con el medio natural.'),
  ('comunidad', 1, 'Corporalidad', 1, 4, 'Identifica las actividades que son cónsonas con la imagen que desea de sí y las lleva a cabo.'),
  ('comunidad', 1, 'Corporalidad', 1, 5, 'Analiza su uso del tiempo y se impone correctivos.'),
  ('comunidad', 1, 'Corporalidad', 1, 6, 'Expone las normas (de seguridad, sanitarias, gerencia, operación) que hay que seguir en el trabajo escogido y por qué existen'),
  ('comunidad', 1, 'Corporalidad', 1, 7, 'Respeta sus horas de sueño.'),
  ('comunidad', 1, 'Corporalidad', 1, 8, 'Pertenece a grupos cuyos propósitos deportivos y recreativos, comparte'),
  ('comunidad', 1, 'Corporalidad', 1, 9, 'Hace un balance positivo de sus logros y actividades.'),
  ('comunidad', 1, 'Creatividad', 2, 10, 'Resume los puntos que considera importantes de una charla o visita y expresa por qué los escogió.'),
  ('comunidad', 1, 'Creatividad', 2, 11, 'Organiza en su Patrulla un proyecto de mejora del medio ambiente y lo lleva a cabo.'),
  ('comunidad', 1, 'Creatividad', 2, 12, 'Comparte con miembros de otras Tropas, un servicio.'),
  ('comunidad', 1, 'Creatividad', 2, 13, 'Participa en eventos fuera de su Unidad, y comparte con personas diferentes a las habituales.'),
  ('comunidad', 1, 'Creatividad', 2, 14, 'Se plantea más de una forma para resolver los problemas sobre los cuales desea actuar.'),
  ('comunidad', 1, 'Creatividad', 2, 15, 'Busca información sobre procesos que están cambiando en el país, y analiza lo que conoce.'),
  ('comunidad', 1, 'Creatividad', 2, 16, 'Contribuye al éxito de proyectos de otros miembros de la Unidad, que hagan aportes a mejorar la calidad de vida de otros o propia.'),
  ('comunidad', 1, 'Creatividad', 2, 17, 'Se vincula con jóvenes de otros Clanes u organizaciones para producir un resultado previamente definido.'),
  ('comunidad', 1, 'Carácter', 3, 18, 'Aplica los valores Scouts cuando determina las normas que deben regir a la Patrulla.'),
  ('comunidad', 1, 'Carácter', 3, 19, 'Emprende una tarea y consulta cómo puede hacerla mejor que en el pasado.'),
  ('comunidad', 1, 'Carácter', 3, 20, 'Describe todos los logros que ha alcanzado hasta este momento de su vida y cuales quiere alcanzar.'),
  ('comunidad', 1, 'Carácter', 3, 21, 'Se vincula con centros de trabajo, haciendo pasantías y determina las características de la labor a diferentes niveles de la organización.'),
  ('comunidad', 1, 'Carácter', 3, 22, 'Lista sus logros y las mejoras que desea en cada tarea que asume'),
  ('comunidad', 1, 'Carácter', 3, 23, 'Busca la opinión de otros cuando considera que su labor no es lo que él esperaba.'),
  ('comunidad', 1, 'Carácter', 3, 24, 'Utiliza productos del país que satisfacen sus necesidades.'),
  ('comunidad', 1, 'Afectividad', 4, 25, 'Colabora en la preservación de espacios para la vida natural.'),
  ('comunidad', 1, 'Afectividad', 4, 26, 'Manifiesta alegría por los logros de sus familiares.'),
  ('comunidad', 1, 'Afectividad', 4, 27, 'Vela por el cumplimiento de normas y costumbres del país, dentro de su unidad.'),
  ('comunidad', 1, 'Afectividad', 4, 28, 'Descubre y desarrolla sus capacidades de autodominio'),
  ('comunidad', 1, 'Afectividad', 4, 29, 'Manifiesta su felicidad y amor a su pareja'),
  ('comunidad', 1, 'Afectividad', 4, 30, 'Acepta el mérito de su propio éxito, sin hacer alarde de ello.'),
  ('comunidad', 1, 'Afectividad', 4, 31, 'Practica actividades en su comunidad y se integra con grupos humanos diferentes.'),
  ('comunidad', 1, 'Sociabilidad', 5, 32, 'Integra a sus actividades Scouts recursos provenientes de la comunidad, sin perjuicio de ésta.'),
  ('comunidad', 1, 'Sociabilidad', 5, 33, 'Adquiere conocimientos para hacer buen uso de los recursos necesarios para lograr bienestar.'),
  ('comunidad', 1, 'Sociabilidad', 5, 34, 'Reconoce las instituciones de servicio de su comunidad y el papel que deben jugar'),
  ('comunidad', 1, 'Sociabilidad', 5, 35, 'Participa activamente en proyectos elaborados por los más experimentados, y para los cuales puede dar aportes positivos'),
  ('comunidad', 1, 'Sociabilidad', 5, 36, 'Se interesa por conocer las características del Escultismo en otras latitudes.'),
  ('comunidad', 1, 'Sociabilidad', 5, 37, 'Aplica en su casa actitudes, habilidades y conocimientos desarrolladas en los Scouts.'),
  ('comunidad', 1, 'Sociabilidad', 5, 38, 'Contribuye en el establecimiento de reglas y normas de los grupos a los cuales pertenece.'),
  ('comunidad', 1, 'Sociabilidad', 5, 39, 'Se involucra en acciones de grupos, para el análisis de los valores éticos que deben regir la conducta humana'),
  ('comunidad', 1, 'Sociabilidad', 5, 40, 'Participa en actividades de servicio que se llevan a cabo en el medio donde se encuentra.'),
  ('comunidad', 1, 'Sociabilidad', 5, 41, 'Reconoce los recursos que existen en su comunidad regional, y los cuidados que deben brindársele para su preservación'),
  ('comunidad', 1, 'Sociabilidad', 5, 42, 'Invita a jóvenes de otras instituciones para que se integren a sus proyectos'),
  ('comunidad', 1, 'Sociabilidad', 5, 43, 'Se integra a acciones para defender la paz en el país y en el mundo.'),
  ('comunidad', 1, 'Sociabilidad', 5, 44, 'Se integra a equipos de trabajo para defender sus derechos y ejercer sus deberes ciudadanos.'),
  ('comunidad', 1, 'Sociabilidad', 5, 45, 'Acepta las normas sociales sin renunciar al derecho de poder cambiarlas.'),
  ('comunidad', 1, 'Espiritualidad', 6, 46, 'Realiza junto a su Unidad las acciones necesarias para restituir las condiciones de vida de un lugar.'),
  ('comunidad', 1, 'Espiritualidad', 6, 47, 'Se inspira en Dios para asumir su papel en la sociedad.'),
  ('comunidad', 1, 'Espiritualidad', 6, 48, 'Expresa abiertamente su Credo de manera cotidiana según las costumbres de su Iglesia y respetando a quienes tengan otra religión'),
  ('comunidad', 1, 'Espiritualidad', 6, 49, 'Entabla conversaciones con otras personas sobre cómo mejorar la forma en que vivimos.'),
  ('comunidad', 1, 'Espiritualidad', 6, 50, 'Busca en su interior cualidades humanas para el bienestar de otros'),
  ('comunidad', 2, 'Corporalidad', 1, 1, 'Participa activamente en la decisión de cómo invertir su tiempo.'),
  ('comunidad', 2, 'Corporalidad', 1, 2, 'Comprende los riesgos físicos y emocionales de una conducta sin autocontrol.'),
  ('comunidad', 2, 'Corporalidad', 1, 3, 'Aprovecha los recursos del aire libre y sus capacidades y evita utilizar los del medio urbano.'),
  ('comunidad', 2, 'Corporalidad', 1, 4, 'Se involucra en su comunidad para mejorarla'),
  ('comunidad', 2, 'Corporalidad', 1, 5, 'Busca recursos alternos, para lograr su bienestar, y que le permiten preservar o mejorar el ambiente'),
  ('comunidad', 2, 'Corporalidad', 1, 6, 'Discute con otros la evolución del organismo humano y como ello influye en la conducta de las personas.'),
  ('comunidad', 2, 'Corporalidad', 1, 7, 'Mantiene un programa de acción que está balanceado entre lo físico, lo social y lo reflexivo.'),
  ('comunidad', 2, 'Corporalidad', 1, 8, 'Cuida la vegetación cuando realiza actividades en un medio natural.'),
  ('comunidad', 2, 'Corporalidad', 1, 9, 'Identifica factores que pueden perjudicar su salud y los evita.'),
  ('comunidad', 2, 'Creatividad', 2, 10, 'Participa en la solución de problemas y tareas buscando vías nuevas en cada ocasión.'),
  ('comunidad', 2, 'Creatividad', 2, 11, 'Aprovecha ideas de otros para crear nuevas soluciones a situaciones de rutina.'),
  ('comunidad', 2, 'Creatividad', 2, 12, 'Prepara el ambiente de reuniones, de forma que los asistentes lo perciban grato.'),
  ('comunidad', 2, 'Creatividad', 2, 13, 'Participa en labores nuevas que le reportan aprendizaje de nuevos conocimientos y destrezas.'),
  ('comunidad', 2, 'Creatividad', 2, 14, 'Se informa de los cambios positivos que se observan en su comunidad.'),
  ('comunidad', 2, 'Creatividad', 2, 15, 'Recorre parajes no conocidos y se vincula con los habitantes para conocer su estilo de vida.'),
  ('comunidad', 2, 'Creatividad', 2, 16, 'Investiga cuáles organizaciones existen en su comunidad para desempeño de actividades productivas y realiza un proyecto en alguna de ellas.'),
  ('comunidad', 2, 'Creatividad', 2, 17, 'Se relaciona con instituciones o personas para investigar los logros del país y a sus principales actores.'),
  ('comunidad', 2, 'Creatividad', 2, 18, 'Invita a su Unidad a personas de otras organizaciones para compartir actividades'),
  ('comunidad', 2, 'Carácter', 3, 19, 'Se plantea nuevas formas de vida para su vida adulta y se prepara para ella.'),
  ('comunidad', 2, 'Carácter', 3, 20, 'Colabora con otros para que dominen una tarea que sabe hacer bien.'),
  ('comunidad', 2, 'Carácter', 3, 21, 'Se prepara con ahínco y acepta los resultados como expresión de su mejor esfuerzo.'),
  ('comunidad', 2, 'Carácter', 3, 22, 'Se responsabiliza por sus acciones.'),
  ('comunidad', 2, 'Carácter', 3, 23, 'Elabora una meta para su crecimiento personal.'),
  ('comunidad', 2, 'Carácter', 3, 24, 'Expresa con libertad lo que disfruta y le gusta.'),
  ('comunidad', 2, 'Afectividad', 4, 25, 'Acepta y comprende el punto de vista y la verdad de los demás.'),
  ('comunidad', 2, 'Afectividad', 4, 26, 'Acude a sus padres y hermanos mayores en busca de respuestas a sus inquietudes.'),
  ('comunidad', 2, 'Afectividad', 4, 27, 'Conversa con sus padres y profesores o tutores los intereses del momento y su visión de su futuro.'),
  ('comunidad', 2, 'Afectividad', 4, 28, 'Ayuda y recibe ayuda de otros, obteniendo de ellos un aprendizaje.'),
  ('comunidad', 2, 'Afectividad', 4, 29, 'Respeta las diferencias de carácter y de intereses de sus familiares.'),
  ('comunidad', 2, 'Afectividad', 4, 30, 'Es responsable de la mejora de su hogar, en compañía de los adultos.'),
  ('comunidad', 2, 'Sociabilidad', 5, 31, 'Se interesa por comprender como se cumplen las normas en la comunidad donde vive, y busca el origen de su vigencia actual.'),
  ('comunidad', 2, 'Sociabilidad', 5, 32, 'Valora positivamente los esfuerzos que se hagan en el país, para su mejora'),
  ('comunidad', 2, 'Sociabilidad', 5, 33, 'Comprende al aporte de Venezuela al desarrollo de otros países.'),
  ('comunidad', 2, 'Sociabilidad', 5, 34, 'Asume tareas concretas cuando está seguro de que tiene suficiente preparación.'),
  ('comunidad', 2, 'Sociabilidad', 5, 35, 'Estudia la realidad de otros pueblos'),
  ('comunidad', 2, 'Sociabilidad', 5, 36, 'Identifica cuales acciones conservacionistas deben realizarse para mejorar su localidad.'),
  ('comunidad', 2, 'Sociabilidad', 5, 37, 'Participa en eventos para dar a conocer los valores del país a personas de otras latitudes.'),
  ('comunidad', 2, 'Sociabilidad', 5, 38, 'Se integra activamente en un proyecto de mejora del medio ambiente, sugiriendo acciones concretas.'),
  ('comunidad', 2, 'Sociabilidad', 5, 39, 'Realiza un servicio junto con la comunidad para ayudar a conservar el medio ambiente'),
  ('comunidad', 2, 'Sociabilidad', 5, 40, 'Se integra a grupos que mantienen instalaciones de uso comunal.'),
  ('comunidad', 2, 'Sociabilidad', 5, 41, 'Se mantiene involucrado con una tarea, perfeccionando su desempeño y proporcionando nuevas alternativas'),
  ('comunidad', 2, 'Sociabilidad', 5, 42, 'Identifican las autoridades que conducen la sociedad en lo social, escolar, religioso, etc.'),
  ('comunidad', 2, 'Sociabilidad', 5, 43, 'Recorre la geografía del país, según sus posibilidades.'),
  ('comunidad', 2, 'Espiritualidad', 6, 44, 'Establece comunicación con las personas más diversas con franca confianza en sí mismo y en sus ideas.'),
  ('comunidad', 2, 'Espiritualidad', 6, 45, 'Protege el medio para que perdure por la eternidad.'),
  ('comunidad', 2, 'Espiritualidad', 6, 46, 'Analiza la importancia de que el hombre viva en armonía con la naturaleza'),
  ('comunidad', 2, 'Espiritualidad', 6, 47, 'Se comunica con personas de pensamientos diferentes de forma armónica.'),
  ('comunidad', 2, 'Espiritualidad', 6, 48, 'Descubre valores en personas de su entorno, con las cuales no comparte intereses'),
  ('comunidad', 2, 'Espiritualidad', 6, 49, 'Invierte tiempo para reflexionar sobre sí mismo y sobre su forma y necesidad de trascender.'),
  ('comunidad', 3, 'Corporalidad', 1, 1, 'Compagina las formas de descanso que le gustan con las obligaciones que le son propias.'),
  ('comunidad', 3, 'Corporalidad', 1, 2, 'Comprende como sus actividades afectan su desarrollo, y escoge las que les permitan preservar su organismo.'),
  ('comunidad', 3, 'Corporalidad', 1, 3, 'Comprende cómo su accionar afecta el medio, se esfuerza por mejorarlo.'),
  ('comunidad', 3, 'Corporalidad', 1, 4, 'Ejecuta acciones para lograr beneplácito e higiene a través del baño y el orden.'),
  ('comunidad', 3, 'Corporalidad', 1, 5, 'En su tiempo libre incluye lapsos para descansar acordes con sus lapsos de actividad.'),
  ('comunidad', 3, 'Corporalidad', 1, 6, 'Identifica medios para adquirir habilidades y contacta a quienes las proveen.'),
  ('comunidad', 3, 'Corporalidad', 1, 7, 'Disfruta estar en grupo y la soledad.'),
  ('comunidad', 3, 'Corporalidad', 1, 8, 'Reconoce los aspectos positivos que los demás ven en él.'),
  ('comunidad', 3, 'Corporalidad', 1, 9, 'Se esfuerza en recoger todo lo utilizado para estudiar, trabajar, vestirse.'),
  ('comunidad', 3, 'Creatividad', 2, 10, 'Promueve y participa en visitas a centros de trabajo junto con sus iguales.'),
  ('comunidad', 3, 'Creatividad', 2, 11, 'Elabora un listado de normas que deben regir la producción de un bien o servicio.'),
  ('comunidad', 3, 'Creatividad', 2, 12, 'Describe con propiedad los aportes de Venezuela a la comunidad internacional de hoy.'),
  ('comunidad', 3, 'Creatividad', 2, 13, 'Busca información sobre los orígenes de la nación moderna, e interpreta la interdependencia de los hechos.'),
  ('comunidad', 3, 'Creatividad', 2, 14, 'Se encarga de ciertos trabajos de mantenimiento, bajo guía de un conocedor.'),
  ('comunidad', 3, 'Creatividad', 2, 15, 'Participa en discusiones con sus iguales y propone vías de acción para atender el tema.'),
  ('comunidad', 3, 'Creatividad', 2, 16, 'Comunica a adultos no Scouts lo que piensa y siente, luego de participar en un proyecto social.'),
  ('comunidad', 3, 'Creatividad', 2, 17, 'Se prepara antes de asumir labores para las cuales requiere destrezas que no tiene.'),
  ('comunidad', 3, 'Creatividad', 2, 18, 'Investiga las oportunidades a su alcance, de estudio en base a sus intereses y medios para completarlos.'),
  ('comunidad', 3, 'Carácter', 3, 19, 'Explica con ejemplos la importancia de vivir de acuerdo con la Ley y la Promesa, y los utiliza en su vida cotidiana.'),
  ('comunidad', 3, 'Carácter', 3, 20, 'Vigila el correcto uso y mantenimiento de los aparatos eléctricos del hogar, para ahorro de energía'),
  ('comunidad', 3, 'Carácter', 3, 21, 'Acepta las observaciones de oro cuando se le pide mejorar su desempeño.'),
  ('comunidad', 3, 'Carácter', 3, 22, 'Vela porque en su Unidad todos vivan de acuerdo con los Valores Scouts.'),
  ('comunidad', 3, 'Carácter', 3, 23, 'Participa en establecer normas y se esfuerza en cumplirlas en forma razonada.'),
  ('comunidad', 3, 'Carácter', 3, 24, 'Busca trabajar al lado de personas con más experiencia, para aprender de ellas.'),
  ('comunidad', 3, 'Carácter', 3, 25, 'Enuncia su vida futura mostrando una imagen positiva de sí mismo.'),
  ('comunidad', 3, 'Afectividad', 4, 26, 'Expresa su visión del mundo y la acepta como propia.'),
  ('comunidad', 3, 'Afectividad', 4, 27, 'Expresa satisfacción por los nuevos conocimientos y habilidades adquiridas.'),
  ('comunidad', 3, 'Afectividad', 4, 28, 'Se relaciona con personas de otro sexo en forma grata y con afecto por parte de los dos.'),
  ('comunidad', 3, 'Afectividad', 4, 29, 'Reconoce en los demás el derecho a ser distintos.'),
  ('comunidad', 3, 'Afectividad', 4, 30, 'Involucra a sus padres en los eventos importantes para sí.'),
  ('comunidad', 3, 'Afectividad', 4, 31, 'Ayuda a los más jóvenes en sus tareas, y en el uso del tiempo libre en forma sana y divertida.'),
  ('comunidad', 3, 'Sociabilidad', 5, 32, 'Se preocupa por mejorar su vivencia de los valores éticos.'),
  ('comunidad', 3, 'Sociabilidad', 5, 33, 'Asiste a eventos en su comunidad para conocer mejor su país.'),
  ('comunidad', 3, 'Sociabilidad', 5, 34, 'Reconoce los recursos de su comunidad local y como puede acceder a ellos.'),
  ('comunidad', 3, 'Sociabilidad', 5, 35, 'Busca conocer las habilidades y conocimientos para asumir tareas que son delicadas o que solo pueden hacerse previa preparación personal.'),
  ('comunidad', 3, 'Sociabilidad', 5, 36, 'Defiende la libre expresión de los hombres.'),
  ('comunidad', 3, 'Sociabilidad', 5, 37, 'Participa en proyectos desarrollo comunitario de carácter interinstitucional.'),
  ('comunidad', 3, 'Sociabilidad', 5, 38, 'Asume una actitud crítica ante la conducta de líderes y figuras públicas de su país.'),
  ('comunidad', 3, 'Sociabilidad', 5, 39, 'Conoce organizaciones sociales de servicio de su comunidad, en las cuales puede prestar ayuda.'),
  ('comunidad', 3, 'Sociabilidad', 5, 40, 'Se integra a actividades al aire libre y vigila que no sea contaminado'),
  ('comunidad', 3, 'Sociabilidad', 5, 41, 'Elabora proyectos de servicio a la comunidad.'),
  ('comunidad', 3, 'Sociabilidad', 5, 42, 'Mantiene contacto con miembros de la Hermandad Scout más allá de las fronteras.'),
  ('comunidad', 3, 'Sociabilidad', 5, 43, 'Acata las leyes vigentes a pesar de no considerarlas justas y busca las razones para su puesta en vigencia'),
  ('comunidad', 3, 'Sociabilidad', 5, 44, 'Se integra a equipos de acción de bienestar colectivo de permanencia en el tiempo.'),
  ('comunidad', 3, 'Espiritualidad', 6, 45, 'Conoce las virtudes de diferentes razas, credos y clases sociales, aceptándolas en su realidad.'),
  ('comunidad', 3, 'Espiritualidad', 6, 46, 'Participa en celebraciones de tradición en su casa y en las de sus amigos.'),
  ('comunidad', 3, 'Espiritualidad', 6, 47, 'Participa en actividades donde refleja su apego a la Vida.'),
  ('comunidad', 3, 'Espiritualidad', 6, 48, 'Identifica los recursos con los cuales cuenta su comunidad para el bienestar del ser humano.'),
  ('comunidad', 3, 'Espiritualidad', 6, 49, 'Enseña a otros como la belleza de la naturaleza es manifestación de la obra de Dios.'),
  ('comunidad', 3, 'Espiritualidad', 6, 50, 'Hace concreta la manifestación personal de su Fe en obras de acción social realizadas en grupo.'),
  ('comunidad', 4, 'Corporalidad', 1, 1, 'Razona cuales actividades son perjudiciales para su desarrollo social.'),
  ('comunidad', 4, 'Corporalidad', 1, 2, 'Distribuye su tiempo entre actividades físicas y mentales, entre acción y pasividad, entre la soledad y el compartir.'),
  ('comunidad', 4, 'Corporalidad', 1, 3, 'Comprende lo perfecto de su persona y agradece a Dios por sus posibilidades y potencialidades.'),
  ('comunidad', 4, 'Corporalidad', 1, 4, 'Manifiesta en su accionar su preocupación por cuidar objetos y espacios.'),
  ('comunidad', 4, 'Corporalidad', 1, 5, 'Describe sus habilidades y debilidades orgánicas y reconoce medios para mejorarlas.'),
  ('comunidad', 4, 'Corporalidad', 1, 6, 'Se alimenta en forma balanceada.'),
  ('comunidad', 4, 'Corporalidad', 1, 7, 'Disfruta la práctica de actividades físicas fuera de su entorno.'),
  ('comunidad', 4, 'Corporalidad', 1, 8, 'Se vincula con grupos y acciones que le hacen sentirse bien y le aportan a su desarrollo personal.'),
  ('comunidad', 4, 'Creatividad', 2, 9, 'Recopila y/o utiliza bienes de servicios relacionados con su interés laboral y determina ventajas y desventajas observadas.'),
  ('comunidad', 4, 'Creatividad', 2, 10, 'Expone verbalmente a sus iguales, cómo se siente ante situaciones novedosas.'),
  ('comunidad', 4, 'Creatividad', 2, 11, 'Contribuye a la mejora de su hogar a través de reparación de algo específico.'),
  ('comunidad', 4, 'Creatividad', 2, 12, 'Informa a sus mayores los logros en sus tareas del equipo.'),
  ('comunidad', 4, 'Creatividad', 2, 13, 'Promueve en la Tropa la ejecución de actividades fuera de lo urbano, a lugares no conocidos.'),
  ('comunidad', 4, 'Creatividad', 2, 14, 'Participa con ideas propias y novedosas, en discusiones destinadas a organizar actividades comunitarias o laborales'),
  ('comunidad', 4, 'Creatividad', 2, 15, 'Busca información de acciones que se estén realizando en otros lugares para ayudar a mejorar las condiciones de vida.'),
  ('comunidad', 4, 'Creatividad', 2, 16, 'Se involucra en labores de mantenimiento y decoración de locales donde realiza actividades'),
  ('comunidad', 4, 'Creatividad', 2, 17, 'Describe el proceso productivo en el cual se ha vinculado incluyendo como su labor le agrega valor al bien o servicio que se entrega'),
  ('comunidad', 4, 'Carácter', 3, 18, 'Reconoce el valor de la heterogeneidad de los miembros de la patrulla.'),
  ('comunidad', 4, 'Carácter', 3, 19, 'Identifica un defecto en su forma de ser y planifica como corregirlo.'),
  ('comunidad', 4, 'Carácter', 3, 20, 'Se muestra satisfecho cuando hace un esfuerzo por actuar bien, sin importar el resultado.'),
  ('comunidad', 4, 'Carácter', 3, 21, 'Se responsabiliza por un proyecto para la mejora de un ambiente natural deteriorado'),
  ('comunidad', 4, 'Carácter', 3, 22, 'Rinde informe del resultado de las labores que asume y lo discute con sus iguales'),
  ('comunidad', 4, 'Carácter', 3, 23, 'Se autoevalúa ante sus compañeros de Unidad, y describe sus destrezas.'),
  ('comunidad', 4, 'Carácter', 3, 24, 'Se expresa de sí mismo con calificativos positivos.'),
  ('comunidad', 4, 'Afectividad', 4, 25, 'Explica su desarrollo sexual, así como el de otro sexo.'),
  ('comunidad', 4, 'Afectividad', 4, 26, 'Participa en actividades que pretenden la felicidad ajena, entendiendo en ellas un acto de amor.'),
  ('comunidad', 4, 'Afectividad', 4, 27, 'Expresa amor sin imponer condiciones apoyado en la pareja.'),
  ('comunidad', 4, 'Afectividad', 4, 28, 'Entiende que el amor en una relación se basa en el respeto y en la necesidad de desarrollarse'),
  ('comunidad', 4, 'Afectividad', 4, 29, 'Comprende que su felicidad personal gira en torno a su capacidad para amar.'),
  ('comunidad', 4, 'Afectividad', 4, 30, 'Participa con su familia en momentos de convivencia diaria.'),
  ('comunidad', 4, 'Afectividad', 4, 31, 'Se acerca a sus padres en momentos de felicidad y tristeza para dar y buscar apoyo.'),
  ('comunidad', 4, 'Sociabilidad', 5, 32, 'Utiliza los recursos disponibles en el lugar del campamento, impactando lo menos posible el ambiente.'),
  ('comunidad', 4, 'Sociabilidad', 5, 33, 'Se relaciona con integrantes de otras organizaciones para conocer su labor.'),
  ('comunidad', 4, 'Sociabilidad', 5, 34, 'Orienta a sus iguales para utilizar adecuadamente las instalaciones de uso comunitario.'),
  ('comunidad', 4, 'Sociabilidad', 5, 35, 'Se involucra con nuevas tareas cuando domina las que puede realizar en un momento determinado.'),
  ('comunidad', 4, 'Sociabilidad', 5, 36, 'Plantea a sus padres y Adultos scouts sus opiniones, acatando las instrucciones que le son dadas.'),
  ('comunidad', 4, 'Sociabilidad', 5, 37, 'Promueve en la Unidad actividades de educación de la comunidad en el cuido del medio ambiente.'),
  ('comunidad', 4, 'Sociabilidad', 5, 38, 'Identifica normas que desea cambiar y razona su escogencia.'),
  ('comunidad', 4, 'Sociabilidad', 5, 39, 'Junto a la Unidad y su comunidad define acciones a seguir para restituir las condiciones de vida de un hábitat natural.'),
  ('comunidad', 4, 'Sociabilidad', 5, 40, 'Utiliza los mecanismos e instancias, para la defensa del individuo.'),
  ('comunidad', 4, 'Sociabilidad', 5, 41, 'Asume compromisos con su comunidad cuando está convencido que le interesan y le son de provecho'),
  ('comunidad', 4, 'Sociabilidad', 5, 42, 'Se vincula con proyectos para la integración de los países.'),
  ('comunidad', 4, 'Sociabilidad', 5, 43, 'Expresa a sus iguales la importancia de convivir con el medio para la preservación de la especie.'),
  ('comunidad', 4, 'Sociabilidad', 5, 44, 'Se acerca a nacionales de otros países y disfruta su compañía.'),
  ('comunidad', 4, 'Espiritualidad', 6, 45, 'Investiga la opinión de otros y relata las conclusiones, aun cuando difieran de las suyas'),
  ('comunidad', 4, 'Espiritualidad', 6, 46, 'Busca el avance propio y el avance de quienes le rodean, a través de valores que mejoran la calidad de vida.'),
  ('comunidad', 4, 'Espiritualidad', 6, 47, 'Participa en proyectos que le permitan mejorar la calidad de convivencia con el medio ambiente.'),
  ('comunidad', 4, 'Espiritualidad', 6, 48, 'Participa en grupos humanos que, con intereses comunes, actúan como pueblo que busca la verdad.'),
  ('comunidad', 4, 'Espiritualidad', 6, 49, 'Busca fortaleza interior para ante los obstáculos para seguir adelante')
) as v(rama, etapa_orden, area, area_orden, orden, descripcion)
join public.etapas e
  on e.rama = v.rama::public.rama_scout
 and e.orden = v.etapa_orden
on conflict (etapa_id, orden) do update set
  rama = excluded.rama,
  area = excluded.area,
  area_orden = excluded.area_orden,
  descripcion = excluded.descripcion;

commit;

-- ===== 0020_unidades_equipos.sql =====
-- Bitácora — Unidades y pequeños equipos
-- Introduce unidades reales (varias por rama) y pequeños equipos reutilizando
-- la tabla subgrupos para no romper la app Flutter.
-- Los usuarios sin rama quedan en la unidad secreta "Staff".

begin;

-- ============================================================
-- 1. Unidades
-- ============================================================

create table if not exists public.unidades (
  id uuid primary key default gen_random_uuid(),
  nombre text not null check (length(btrim(nombre)) > 0),
  tipo public.rama_scout,
  es_staff boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint unidades_tipo_staff_check check (
    (es_staff and tipo is null)
    or (not es_staff and tipo is not null)
  )
);

create unique index if not exists unidades_nombre_unique
  on public.unidades (lower(nombre));

create unique index if not exists unidades_staff_unique
  on public.unidades (es_staff)
  where es_staff;

drop trigger if exists unidades_set_updated_at on public.unidades;
create trigger unidades_set_updated_at
before update on public.unidades
for each row execute function public.set_updated_at();

-- Una unidad inicial por cada rama existente.
insert into public.unidades (nombre, tipo, es_staff)
select v.nombre, v.tipo::public.rama_scout, false
from (
  values
    ('Manada', 'manada'),
    ('Tropa', 'tropa'),
    ('Comunidad', 'comunidad'),
    ('Clan', 'clan')
) as v(nombre, tipo)
where not exists (
  select 1
  from public.unidades u
  where u.tipo = v.tipo::public.rama_scout
    and not u.es_staff
);

-- La unidad Staff es única y solo la ve el admin.
do $$
begin
  if not exists (select 1 from public.unidades where es_staff) then
    insert into public.unidades (nombre, tipo, es_staff)
    values ('Staff', null, true)
    on conflict (lower(nombre)) do update
      set tipo = null,
          es_staff = true;
  end if;
end;
$$;

-- ============================================================
-- 2. Pequeños equipos (tabla subgrupos por compatibilidad)
-- ============================================================

alter table public.subgrupos
  add column if not exists unidad_id uuid references public.unidades (id) on delete cascade;

alter table public.subgrupos
  add column if not exists es_sin_asignar boolean not null default false;

alter table public.subgrupos
  alter column rama drop not null;

alter table public.subgrupos
  drop constraint if exists subgrupos_tipo_rama_check;

alter table public.subgrupos
  add constraint subgrupos_tipo_rama_check check (
    (tipo = 'patrulla' and rama = 'tropa')
    or (tipo = 'equipo' and rama in ('manada', 'comunidad', 'clan'))
    or (tipo = 'equipo' and rama is null)
  );

alter table public.subgrupos
  drop constraint if exists subgrupos_rama_tipo_nombre_unique;

create unique index if not exists subgrupos_unidad_nombre_unique
  on public.subgrupos (unidad_id, lower(nombre));

create unique index if not exists subgrupos_sin_asignar_unique
  on public.subgrupos (unidad_id)
  where es_sin_asignar;

-- Equipos existentes: se asignan a la primera unidad de su rama.
update public.subgrupos s
set unidad_id = (
  select u.id
  from public.unidades u
  where not u.es_staff
    and u.tipo = s.rama
  order by u.created_at, u.id
  limit 1
)
where s.unidad_id is null
  and s.rama is not null;

-- Cualquier equipo huérfano cae en Staff.
update public.subgrupos
set unidad_id = (select id from public.unidades where es_staff limit 1)
where unidad_id is null;

alter table public.subgrupos
  alter column unidad_id set not null;

-- Un equipo "Sin asignar" por unidad.
insert into public.subgrupos (unidad_id, nombre, tipo, rama, es_sin_asignar)
select
  u.id,
  'Sin asignar',
  case
    when u.tipo = 'tropa' then 'patrulla'::public.tipo_subgrupo
    else 'equipo'::public.tipo_subgrupo
  end,
  u.tipo,
  true
from public.unidades u
where not exists (
  select 1
  from public.subgrupos s
  where s.unidad_id = u.id
    and s.es_sin_asignar
)
on conflict do nothing;

-- Si ya existía un equipo llamado "Sin asignar", se marca como tal.
update public.subgrupos s
set es_sin_asignar = true
from public.unidades u
where s.unidad_id = u.id
  and lower(s.nombre) = 'sin asignar'
  and not exists (
    select 1
    from public.subgrupos x
    where x.unidad_id = u.id
      and x.es_sin_asignar
  );

create index if not exists subgrupos_unidad_idx
  on public.subgrupos (unidad_id, es_sin_asignar, nombre);

-- ============================================================
-- 3. Perfiles: unidad, equipo y liderazgo
-- ============================================================

alter table public.profiles
  add column if not exists unidad_id uuid references public.unidades (id) on delete restrict;

alter table public.profiles
  add column if not exists es_lider boolean not null default false;

-- El trigger viejo no conoce unidades; se recrea al final.
drop trigger if exists profiles_validar_subgrupo on public.profiles;

alter table public.profiles
  drop constraint if exists profiles_rol_rama_check;

-- Asignar unidad por rama.
update public.profiles p
set unidad_id = (
  select u.id
  from public.unidades u
  where not u.es_staff
    and u.tipo = p.rama
  order by u.created_at, u.id
  limit 1
)
where p.unidad_id is null
  and p.rama is not null;

-- Sin rama (admin, pendientes, staff) → Staff.
update public.profiles
set unidad_id = (select id from public.unidades where es_staff limit 1)
where unidad_id is null;

-- Quitar equipos que no correspondan a la unidad.
update public.profiles p
set subgrupo_id = null
where p.rol = 'joven'
  and p.subgrupo_id is not null
  and not exists (
    select 1
    from public.subgrupos s
    where s.id = p.subgrupo_id
      and s.unidad_id = p.unidad_id
  );

-- Todo joven queda en un equipo; si no tiene, en "Sin asignar".
update public.profiles p
set subgrupo_id = (
  select s.id
  from public.subgrupos s
  where s.unidad_id = p.unidad_id
    and s.es_sin_asignar
  order by s.created_at, s.id
  limit 1
)
where p.rol = 'joven'
  and p.subgrupo_id is null;

update public.profiles
set subgrupo_id = null
where rol in ('admin', 'adulto')
  and subgrupo_id is not null;

-- Líder solo aplica a jóvenes de Tropa/Comunidad.
update public.profiles p
set es_lider = false
where p.rol <> 'joven'
  or p.es_lider
     and exists (
       select 1
       from public.unidades u
       where u.id = p.unidad_id
         and (u.es_staff or u.tipo not in ('tropa', 'comunidad'))
     );

-- Sincronizar rama con la unidad.
update public.profiles p
set rama = case when u.es_staff then null else u.tipo end
from public.unidades u
where p.unidad_id = u.id
  and p.rama is distinct from (case when u.es_staff then null else u.tipo end);

alter table public.profiles
  alter column unidad_id set not null;

alter table public.profiles
  add constraint profiles_rol_rama_check check (
    (rol = 'admin' and subgrupo_id is null and es_lider = false)
    or (rol = 'adulto' and subgrupo_id is null and es_lider = false)
    or (rol = 'joven' and subgrupo_id is not null)
  );

create index if not exists profiles_unidad_idx
  on public.profiles (unidad_id, rol);

create index if not exists profiles_equipo_idx
  on public.profiles (subgrupo_id, rol);

-- ============================================================
-- 4. Funciones de alcance
-- ============================================================

create or replace function public.current_unidad()
returns uuid
language sql
stable
security definer
set search_path = public, auth
as $$
  select unidad_id
  from public.profiles
  where id = auth.uid();
$$;

create or replace function public.current_equipo()
returns uuid
language sql
stable
security definer
set search_path = public, auth
as $$
  select subgrupo_id
  from public.profiles
  where id = auth.uid();
$$;

create or replace function public.is_lider()
returns boolean
language sql
stable
security definer
set search_path = public, auth
as $$
  select coalesce(
    (
      select rol = 'joven' and es_lider
      from public.profiles
      where id = auth.uid()
    ),
    false
  );
$$;

create or replace function public.puede_ver_joven(p_joven_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, auth
as $$
  select exists (
    select 1
    from public.profiles p
    join public.unidades u on u.id = p.unidad_id
    where p.id = p_joven_id
      and (
        p.id = auth.uid()
        or public.is_admin()
        or (
          public.is_adulto()
          and not u.es_staff
          and p.unidad_id = public.current_unidad()
        )
        or (
          public.is_lider()
          and not u.es_staff
          and p.subgrupo_id = public.current_equipo()
        )
      )
  );
$$;

create or replace function public.puede_ver_evidencia(p_joven_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, auth
as $$
  select public.puede_ver_joven(p_joven_id);
$$;

comment on function public.puede_ver_joven(uuid) is
  'Admin, el propio joven, adulto de la unidad o líder del pequeño equipo.';

comment on function public.puede_ver_evidencia(uuid) is
  'Autor, adulto de la unidad, líder del equipo o admin. Solo lectura para adulto/líder.';

-- ============================================================
-- 5. Validaciones de perfil
-- ============================================================

create or replace function public.validar_subgrupo_profile()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_tipo public.rama_scout;
  v_staff boolean;
  v_equipo_unidad uuid;
  v_equipo_rama public.rama_scout;
begin
  if new.unidad_id is null then
    raise exception 'El perfil debe pertenecer a una unidad';
  end if;

  select u.tipo, u.es_staff
  into v_tipo, v_staff
  from public.unidades u
  where u.id = new.unidad_id;

  if not found then
    raise exception 'La unidad no existe';
  end if;

  new.rama := case when v_staff then null else v_tipo end;

  if new.rol = 'admin' then
    if new.subgrupo_id is not null or new.es_lider then
      raise exception 'El admin no tiene equipo ni es líder';
    end if;
    return new;
  end if;

  if new.rol = 'adulto' then
    if new.subgrupo_id is not null or new.es_lider then
      raise exception 'El adulto no tiene equipo ni es líder';
    end if;
    return new;
  end if;

  if new.subgrupo_id is null then
    raise exception 'El joven debe tener un pequeño equipo';
  end if;

  select s.unidad_id, s.rama
  into v_equipo_unidad, v_equipo_rama
  from public.subgrupos s
  where s.id = new.subgrupo_id;

  if not found then
    raise exception 'El pequeño equipo no existe';
  end if;

  if v_equipo_unidad is distinct from new.unidad_id then
    raise exception 'El equipo no pertenece a la unidad del joven';
  end if;

  if v_staff then
    if new.es_lider then
      raise exception 'La unidad Staff no tiene líderes';
    end if;
  else
    if v_equipo_rama is distinct from v_tipo then
      raise exception 'El equipo no pertenece a la rama de la unidad';
    end if;

    if new.es_lider and v_tipo not in ('tropa', 'comunidad') then
      raise exception 'Solo Tropa y Comunidad tienen líderes';
    end if;
  end if;

  return new;
end;
$$;

create or replace function public.proteger_campos_profile()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  if auth.uid() is null or public.is_admin() then
    return new;
  end if;

  -- El adulto puede gestionar jóvenes de su unidad: nombres, equipo y estado.
  if public.is_adulto()
     and old.rol = 'joven'
     and old.unidad_id = public.current_unidad()
     and new.rol = old.rol
     and new.unidad_id is not distinct from old.unidad_id
     and new.rama is not distinct from old.rama
     and new.email is not distinct from old.email
     and new.es_lider is not distinct from old.es_lider then
    return new;
  end if;

  if old.rol is distinct from new.rol
     or old.unidad_id is distinct from new.unidad_id
     or old.rama is distinct from new.rama
     or old.subgrupo_id is distinct from new.subgrupo_id
     or old.activo is distinct from new.activo
     or old.email is distinct from new.email
     or old.es_lider is distinct from new.es_lider then
    raise exception 'No tienes permiso para modificar rol, unidad, rama, equipo, estado, liderazgo o email';
  end if;

  return new;
end;
$$;

drop trigger if exists profiles_validar_subgrupo on public.profiles;
create trigger profiles_validar_subgrupo
before insert or update on public.profiles
for each row execute function public.validar_subgrupo_profile();

-- ============================================================
-- 6. Triggers de unidades y equipos
-- ============================================================

create or replace function public.crear_equipo_sin_asignar()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.subgrupos (
    unidad_id,
    nombre,
    tipo,
    rama,
    es_sin_asignar
  )
  values (
    new.id,
    'Sin asignar',
    case
      when new.tipo = 'tropa' then 'patrulla'::public.tipo_subgrupo
      else 'equipo'::public.tipo_subgrupo
    end,
    new.tipo,
    true
  )
  on conflict do nothing;

  return new;
end;
$$;

drop trigger if exists unidades_crear_equipo_sin_asignar on public.unidades;
create trigger unidades_crear_equipo_sin_asignar
after insert on public.unidades
for each row execute function public.crear_equipo_sin_asignar();

create or replace function public.reasignar_equipo_antes_borrar()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_sin_asignar uuid;
begin
  if old.es_sin_asignar then
    -- Se permite solo al borrar una unidad vacía (cascade). El backoffice
    -- bloquea el borrado directo del equipo "Sin asignar".
    if exists (
      select 1
      from public.profiles
      where subgrupo_id = old.id
    ) then
      raise exception 'No se puede eliminar el equipo Sin asignar con jóvenes asignados';
    end if;
    return old;
  end if;

  select id
  into v_sin_asignar
  from public.subgrupos
  where unidad_id = old.unidad_id
    and es_sin_asignar
  limit 1;

  if v_sin_asignar is null then
    raise exception 'La unidad no tiene equipo Sin asignar';
  end if;

  update public.profiles
  set subgrupo_id = v_sin_asignar
  where subgrupo_id = old.id;

  return old;
end;
$$;

drop trigger if exists subgrupos_reasignar_antes_borrar on public.subgrupos;
create trigger subgrupos_reasignar_antes_borrar
before delete on public.subgrupos
for each row execute function public.reasignar_equipo_antes_borrar();

-- ============================================================
-- 7. RLS
-- ============================================================

alter table public.unidades enable row level security;

drop policy if exists "unidades_select_scope" on public.unidades;
create policy "unidades_select_scope"
on public.unidades for select
to authenticated
using (
  public.is_admin()
  or (id = public.current_unidad() and not es_staff)
);

drop policy if exists "unidades_admin_all" on public.unidades;
create policy "unidades_admin_all"
on public.unidades for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

grant select, insert, update, delete on public.unidades to authenticated;
revoke all on public.unidades from anon;

-- Subgrupos / pequeños equipos.
drop policy if exists "subgrupos_select_authenticated" on public.subgrupos;
drop policy if exists "subgrupos_select_scope" on public.subgrupos;
drop policy if exists "subgrupos_admin_all" on public.subgrupos;
drop policy if exists "subgrupos_adulto_manage" on public.subgrupos;

create policy "subgrupos_select_scope"
on public.subgrupos for select
to authenticated
using (
  public.is_admin()
  or (
    unidad_id = public.current_unidad()
    and not exists (
      select 1
      from public.unidades u
      where u.id = unidad_id
        and u.es_staff
    )
  )
);

create policy "subgrupos_admin_all"
on public.subgrupos for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

create policy "subgrupos_adulto_manage"
on public.subgrupos for all
to authenticated
using (
  public.is_adulto()
  and unidad_id = public.current_unidad()
  and not exists (
    select 1
    from public.unidades u
    where u.id = unidad_id
      and u.es_staff
  )
)
with check (
  public.is_adulto()
  and unidad_id = public.current_unidad()
  and not exists (
    select 1
    from public.unidades u
    where u.id = unidad_id
      and u.es_staff
  )
);

-- Perfiles.
drop policy if exists "profiles_select_own_admin_adulto" on public.profiles;
drop policy if exists "profiles_select_scope" on public.profiles;
create policy "profiles_select_scope"
on public.profiles for select
to authenticated
using (
  id = auth.uid()
  or public.is_admin()
  or (
    public.is_adulto()
    and rol = 'joven'
    and unidad_id = public.current_unidad()
    and not exists (
      select 1
      from public.unidades u
      where u.id = unidad_id
        and u.es_staff
    )
  )
  or (
    public.is_lider()
    and rol = 'joven'
    and subgrupo_id = public.current_equipo()
    and not exists (
      select 1
      from public.unidades u
      where u.id = unidad_id
        and u.es_staff
    )
  )
);

drop policy if exists "profiles_update_own_admin_adulto" on public.profiles;
drop policy if exists "profiles_update_scope" on public.profiles;
create policy "profiles_update_scope"
on public.profiles for update
to authenticated
using (
  id = auth.uid()
  or public.is_admin()
  or (
    public.is_adulto()
    and rol = 'joven'
    and unidad_id = public.current_unidad()
    and not exists (
      select 1
      from public.unidades u
      where u.id = unidad_id
        and u.es_staff
    )
  )
)
with check (
  id = auth.uid()
  or public.is_admin()
  or (
    public.is_adulto()
    and rol = 'joven'
    and unidad_id = public.current_unidad()
    and not exists (
      select 1
      from public.unidades u
      where u.id = unidad_id
        and u.es_staff
    )
  )
);

-- Storage de evidencias: usa la misma regla que la ficha.
drop policy if exists "evidencias_media_select_own_or_adulto"
  on storage.objects;

create policy "evidencias_media_select_own_or_adulto"
on storage.objects for select
to authenticated
using (
  bucket_id = 'evidencias-media'
  and exists (
    select 1
    from public.profiles p
    where p.id::text = (storage.foldername(name))[1]
      and public.puede_ver_joven(p.id)
  )
);

-- ============================================================
-- 8. Comentarios
-- ============================================================

comment on table public.unidades is
  'Unidades reales del grupo. Varias por rama. Staff es oculta y solo la ve el admin.';

comment on column public.subgrupos.unidad_id is
  'Unidad a la que pertenece el pequeño equipo.';

comment on column public.subgrupos.es_sin_asignar is
  'Equipo por defecto de la unidad; no se puede eliminar.';

comment on column public.profiles.unidad_id is
  'Unidad del adulto o joven. Staff para perfiles sin rama.';

comment on column public.profiles.es_lider is
  'Joven líder de Tropa (guía) o Comunidad (coordinador).';

commit;

-- ===== 0021_self_signup_unidad.sql =====
-- Bitácora — Registro autónomo con unidad y pequeño equipo
-- El registro de Flutter muestra unidades y equipos reales.
-- Si no llega unidad/equipo, el perfil cae en la unidad Staff, inactivo.

begin;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_email text;
  v_nombres text;
  v_apellidos text;
  v_unidad_text text;
  v_equipo_text text;
  v_rama_text text;
  v_unidad public.unidades%rowtype;
  v_equipo public.subgrupos%rowtype;
  v_staff public.unidades%rowtype;
  v_staff_equipo public.subgrupos%rowtype;
  v_activo boolean := false;
  v_unidad_asignada uuid;
  v_equipo_asignado uuid;
  v_rama public.rama_scout;
  v_unidades_tipo integer;
begin
  -- Los %rowtype deben quedar asignados antes de leer sus campos.
  v_unidad := null;
  v_equipo := null;
  v_staff := null;
  v_staff_equipo := null;

  v_email := lower(coalesce(new.email, new.id::text || '@pendiente.local'));
  v_nombres := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'nombres', '')), '');
  v_apellidos := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'apellidos', '')), '');
  v_unidad_text := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'unidad_id', '')), '');
  v_equipo_text := nullif(
    btrim(
      coalesce(
        new.raw_user_meta_data ->> 'subgrupo_id',
        new.raw_user_meta_data ->> 'equipo_id',
        ''
      )
    ),
    ''
  );
  v_rama_text := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'rama', '')), '');

  -- Unidad elegida por el joven.
  if v_unidad_text is not null then
    select *
    into v_unidad
    from public.unidades
    where id::text = v_unidad_text
      and not es_staff;
  end if;

  -- Compatibilidad con clientes viejos que solo mandan la rama.
  if v_unidad.id is null
     and v_rama_text is not null
     and v_rama_text in ('manada', 'tropa', 'comunidad', 'clan') then
    select count(*)
    into v_unidades_tipo
    from public.unidades
    where tipo = v_rama_text::public.rama_scout
      and not es_staff;

    if v_unidades_tipo = 1 then
      select *
      into v_unidad
      from public.unidades
      where tipo = v_rama_text::public.rama_scout
        and not es_staff
      order by created_at, id
      limit 1;
    end if;
  end if;

  if v_unidad.id is not null then
    v_unidad_asignada := v_unidad.id;
    v_rama := v_unidad.tipo;
    v_activo := true;

    if v_equipo_text is not null then
      select *
      into v_equipo
      from public.subgrupos
      where id::text = v_equipo_text
        and unidad_id = v_unidad.id;
    end if;

    if v_equipo.id is null then
      select *
      into v_equipo
      from public.subgrupos
      where unidad_id = v_unidad.id
        and es_sin_asignar
      limit 1;
    end if;

    v_equipo_asignado := v_equipo.id;
  else
    -- Sin unidad válida: Staff, oculto y sin acceso a catálogo.
    select *
    into v_staff
    from public.unidades
    where es_staff
    limit 1;

    select *
    into v_staff_equipo
    from public.subgrupos
    where unidad_id = v_staff.id
      and es_sin_asignar
    limit 1;

    v_unidad_asignada := v_staff.id;
    v_equipo_asignado := v_staff_equipo.id;
    v_rama := null;
    v_activo := false;
  end if;

  if v_unidad_asignada is null or v_equipo_asignado is null then
    raise exception 'No hay unidad o equipo disponible para el registro';
  end if;

  insert into public.profiles (
    id,
    nombres,
    apellidos,
    email,
    rol,
    rama,
    unidad_id,
    subgrupo_id,
    es_lider,
    activo
  )
  values (
    new.id,
    coalesce(v_nombres, split_part(v_email, '@', 1)),
    coalesce(v_apellidos, ''),
    v_email,
    'joven',
    v_rama,
    v_unidad_asignada,
    v_equipo_asignado,
    false,
    v_activo
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

comment on function public.handle_new_user() is
  'Crea el perfil del joven en la unidad/equipo elegidos. Sin unidad válida cae en Staff, inactivo.';

-- Registro público: solo nombres de unidades/equipos, nunca miembros.
create or replace function public.unidades_registro()
returns table (
  unidad_id uuid,
  unidad_nombre text,
  tipo public.rama_scout,
  equipo_id uuid,
  equipo_nombre text,
  es_sin_asignar boolean
)
language sql
stable
security definer
set search_path = public
as $$
  select
    u.id,
    u.nombre,
    u.tipo,
    s.id,
    s.nombre,
    s.es_sin_asignar
  from public.unidades u
  join public.subgrupos s on s.unidad_id = u.id
  where not u.es_staff
  order by u.tipo, u.nombre, s.es_sin_asignar desc, s.nombre;
$$;

grant execute on function public.unidades_registro() to anon, authenticated;

comment on function public.unidades_registro() is
  'Unidades y equipos disponibles para el registro público. No expone miembros.';

commit;

-- ===== 0022_fechas_metas.sql =====
-- Bitácora — Fechas meta y fecha real de logros y metas de Clan
-- Cada meta puede tener una fecha objetivo y una fecha real de cumplimiento.
-- Para indicadores se guardan en logros_joven; para Clan, en clan_metas_joven.

begin;

alter table public.logros_joven
  add column if not exists fecha_meta date,
  add column if not exists fecha_real date,
  add column if not exists nota text;

-- Los logros ya existentes se consideran cumplidos en su fecha de creación.
update public.logros_joven
set fecha_real = created_at::date
where fecha_real is null;

drop policy if exists "logros_joven_update_own" on public.logros_joven;
create policy "logros_joven_update_own"
on public.logros_joven for update
to authenticated
using (joven_id = auth.uid())
with check (joven_id = auth.uid());

create table if not exists public.clan_metas_joven (
  id uuid primary key default gen_random_uuid(),
  joven_id uuid not null references public.profiles (id) on delete cascade,
  etapa_id uuid not null references public.etapas (id) on delete cascade,
  actividad_id uuid references public.clan_actividades (id) on delete cascade,
  personal_id uuid references public.clan_actividades_personales (id) on delete cascade,
  fecha_meta date,
  fecha_real date,
  nota text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint clan_metas_referencia_check check (
    num_nonnulls(actividad_id, personal_id) = 1
  )
);

create unique index if not exists clan_metas_actividad_unique
  on public.clan_metas_joven (joven_id, etapa_id, actividad_id)
  where actividad_id is not null;

create unique index if not exists clan_metas_personal_unique
  on public.clan_metas_joven (joven_id, etapa_id, personal_id)
  where personal_id is not null;

create index if not exists clan_metas_joven_idx
  on public.clan_metas_joven (joven_id, etapa_id, created_at);

create or replace function public.validar_clan_meta()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_rol public.rol_usuario;
  v_rama public.rama_scout;
  v_activo boolean;
  v_etapa_rama public.rama_scout;
begin
  select p.rol, p.rama, p.activo
  into v_rol, v_rama, v_activo
  from public.profiles p
  where p.id = new.joven_id;

  if not found then
    raise exception 'El perfil del joven no existe';
  end if;

  if v_rol <> 'joven' then
    raise exception 'Solo los jóvenes pueden planificar metas';
  end if;

  if not v_activo then
    raise exception 'El perfil del joven está inactivo';
  end if;

  if v_rama is distinct from 'clan' then
    raise exception 'Las metas de Clan requieren un perfil de Clan';
  end if;

  select e.rama
  into v_etapa_rama
  from public.etapas e
  where e.id = new.etapa_id;

  if not found or v_etapa_rama is distinct from 'clan' then
    raise exception 'La etapa de Clan no existe';
  end if;

  if new.actividad_id is not null then
    if not exists (
      select 1
      from public.clan_actividades a
      where a.id = new.actividad_id
    ) then
      raise exception 'La actividad de Clan no existe';
    end if;
  elsif new.personal_id is not null then
    if not exists (
      select 1
      from public.clan_actividades_personales p
      where p.id = new.personal_id
        and p.joven_id = new.joven_id
        and p.etapa_id = new.etapa_id
    ) then
      raise exception 'La actividad personal no pertenece al joven o a la etapa';
    end if;
  end if;

  if auth.uid() is not null and auth.uid() <> new.joven_id then
    raise exception 'No puedes planificar metas para otro joven';
  end if;

  return new;
end;
$$;

drop trigger if exists clan_metas_set_updated_at on public.clan_metas_joven;
create trigger clan_metas_set_updated_at
before update on public.clan_metas_joven
for each row execute function public.set_updated_at();

drop trigger if exists clan_metas_validar on public.clan_metas_joven;
create trigger clan_metas_validar
before insert or update on public.clan_metas_joven
for each row execute function public.validar_clan_meta();

alter table public.clan_metas_joven enable row level security;

drop policy if exists "clan_metas_select_own_or_adulto" on public.clan_metas_joven;
create policy "clan_metas_select_own_or_adulto"
on public.clan_metas_joven for select
to authenticated
using (public.puede_ver_evidencia(joven_id));

drop policy if exists "clan_metas_insert_own" on public.clan_metas_joven;
create policy "clan_metas_insert_own"
on public.clan_metas_joven for insert
to authenticated
with check (
  joven_id = auth.uid()
  and public.is_joven()
);

drop policy if exists "clan_metas_update_own" on public.clan_metas_joven;
create policy "clan_metas_update_own"
on public.clan_metas_joven for update
to authenticated
using (joven_id = auth.uid())
with check (joven_id = auth.uid());

drop policy if exists "clan_metas_delete_own" on public.clan_metas_joven;
create policy "clan_metas_delete_own"
on public.clan_metas_joven for delete
to authenticated
using (joven_id = auth.uid());

grant select, insert, update, delete on public.clan_metas_joven to authenticated;
revoke all on public.clan_metas_joven from anon;

comment on table public.clan_metas_joven is
  'Planificación de metas de Clan por joven, etapa y actividad.';
comment on column public.logros_joven.fecha_meta is
  'Fecha objetivo para lograr el indicador.';
comment on column public.logros_joven.fecha_real is
  'Fecha en que el joven marcó el indicador como logrado.';

commit;
