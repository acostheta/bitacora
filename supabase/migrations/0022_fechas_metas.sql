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
