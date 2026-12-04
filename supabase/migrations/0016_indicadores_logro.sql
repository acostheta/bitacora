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
