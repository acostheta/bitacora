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
