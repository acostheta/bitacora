-- Bitácora — Aplicar todo el esquema y los seeds
-- Pegar completo en Supabase Dashboard > SQL Editor > Run.
-- Generado desde 0001 a 0010.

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
