-- Bitácora — Aplicar todo el esquema y el seed de Tropa
-- Pegar completo en Supabase Dashboard > SQL Editor > Run.
-- Generado desde 0001 a 0005.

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


-- Bitácora — Seed del catálogo de Tropa
-- Solo se siembra Tropa en esta iteración.
-- Es idempotente: se puede ejecutar varias veces.

begin;

insert into public.subgrupos (nombre, tipo, rama)
values ('Patrulla Águila', 'patrulla', 'tropa')
on conflict (rama, tipo, nombre) do nothing;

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
on conflict (etapa_id, grupo, nombre) do update set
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
on conflict (etapa_id, grupo, nombre) do update set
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
on conflict (etapa_id, grupo, nombre) do update set
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  orden = excluded.orden,
  grupo_orden = excluded.grupo_orden;

commit;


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
on conflict (etapa_id, grupo, nombre) do update set
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  orden = excluded.orden,
  grupo_orden = excluded.grupo_orden,
  grupo_minimo = excluded.grupo_minimo;

commit;


-- Bitácora — Permitir varias evidencias por requisito
-- Cada fila de evidencias representa un archivo (foto o video).
-- Una prueba puede tener varias filas.

begin;

alter table public.evidencias
  drop constraint if exists evidencias_joven_prueba_unique;

create index if not exists evidencias_joven_prueba_idx
  on public.evidencias (joven_id, prueba_id);

commit;


-- Bitácora — Renombrar el grupo de Aventurero
-- De "Requisitos de la etapa" a "Pruebas de la etapa".

begin;

update public.pruebas
set grupo = 'Pruebas de la etapa'
where grupo = 'Requisitos de la etapa';

commit;
