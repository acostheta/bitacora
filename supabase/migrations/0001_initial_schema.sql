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
  or exists (
    select 1
    from public.etapas e
    where e.id = pruebas.etapa_id
      and e.rama = public.current_rama()
      and public.current_rama() in ('manada', 'tropa', 'clan')
  )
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
