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
