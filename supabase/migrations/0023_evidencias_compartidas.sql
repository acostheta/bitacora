-- Bitácora — Evidencias compartidas con miembros de la unidad/patrulla/equipo
-- Una evidencia puede etiquetar a varios jóvenes y contar para todos ellos.

begin;

create table if not exists public.evidencia_participantes (
  id uuid primary key default gen_random_uuid(),
  evidencia_id uuid not null references public.evidencias (id) on delete cascade,
  joven_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint evidencia_participantes_unique unique (evidencia_id, joven_id)
);

create index if not exists evidencia_participantes_joven_idx
  on public.evidencia_participantes (joven_id, created_at);

create index if not exists evidencia_participantes_evidencia_idx
  on public.evidencia_participantes (evidencia_id);

create or replace function public.validar_evidencia_participante()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_owner_id uuid;
  v_owner_rol public.rol_usuario;
  v_owner_rama public.rama_scout;
  v_owner_unidad uuid;
  v_owner_equipo uuid;
  v_joven_rol public.rol_usuario;
  v_joven_activo boolean;
  v_joven_rama public.rama_scout;
  v_joven_unidad uuid;
  v_joven_equipo uuid;
begin
  select e.joven_id, p.rol, p.rama, p.unidad_id, p.subgrupo_id
  into v_owner_id, v_owner_rol, v_owner_rama, v_owner_unidad, v_owner_equipo
  from public.evidencias e
  join public.profiles p on p.id = e.joven_id
  where e.id = new.evidencia_id;

  if not found then
    raise exception 'La evidencia no existe';
  end if;

  if exists (
    select 1
    from public.evidencias e
    where e.id = new.evidencia_id
      and e.clan_personal_id is not null
  ) then
    raise exception 'Las actividades personales no se comparten';
  end if;

  select p.rol, p.activo, p.rama, p.unidad_id, p.subgrupo_id
  into v_joven_rol, v_joven_activo, v_joven_rama, v_joven_unidad, v_joven_equipo
  from public.profiles p
  where p.id = new.joven_id;

  if not found then
    raise exception 'El miembro etiquetado no existe';
  end if;

  if v_owner_rol <> 'joven' or v_joven_rol <> 'joven' then
    raise exception 'Solo los jóvenes pueden compartir evidencias';
  end if;

  if not v_joven_activo then
    raise exception 'El miembro etiquetado está inactivo';
  end if;

  if new.joven_id = v_owner_id then
    raise exception 'No es necesario etiquetar al dueño de la evidencia';
  end if;

  if v_owner_rama = 'manada' then
    if v_joven_rama is distinct from 'manada'
       or v_joven_unidad is distinct from v_owner_unidad then
      raise exception 'El miembro no pertenece a la unidad de Manada';
    end if;
  elsif v_owner_rama = 'tropa' then
    if v_owner_equipo is null
       or v_joven_equipo is distinct from v_owner_equipo then
      raise exception 'El miembro no pertenece a la patrulla';
    end if;
  elsif v_owner_rama = 'clan' then
    if v_joven_rama is distinct from 'clan'
       or not (
         v_joven_unidad = v_owner_unidad
         or (
           v_owner_equipo is not null
           and v_joven_equipo = v_owner_equipo
         )
       ) then
      raise exception 'El miembro no pertenece a la unidad o equipo de Clan';
    end if;
  elsif v_owner_rama = 'comunidad' then
    if v_joven_rama is distinct from 'comunidad'
       or v_joven_unidad is distinct from v_owner_unidad then
      raise exception 'El miembro no pertenece a la unidad de Comunidad';
    end if;
  else
    raise exception 'La rama de la evidencia no es válida';
  end if;

  if auth.uid() is not null and auth.uid() <> v_owner_id then
    raise exception 'Solo el dueño de la evidencia puede etiquetar miembros';
  end if;

  if tg_op = 'UPDATE' then
    if new.evidencia_id <> old.evidencia_id
       or new.joven_id <> old.joven_id then
      raise exception 'No se puede mover un participante de evidencia';
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists evidencia_participantes_validar
  on public.evidencia_participantes;
create trigger evidencia_participantes_validar
before insert or update on public.evidencia_participantes
for each row execute function public.validar_evidencia_participante();

-- Funciones auxiliares SECURITY DEFINER para evitar recursión entre las
-- políticas de evidencias y evidencia_participantes.
create or replace function public.evidencia_es_propia(p_evidencia_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, auth
as $$
  select exists (
    select 1
    from public.evidencias e
    where e.id = p_evidencia_id
      and e.joven_id = auth.uid()
  );
$$;

create or replace function public.puede_ver_evidencia_id(p_evidencia_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, auth
as $$
  select exists (
    select 1
    from public.evidencias e
    where e.id = p_evidencia_id
      and public.puede_ver_evidencia(e.joven_id)
  );
$$;

grant execute on function public.evidencia_es_propia(uuid) to authenticated;
grant execute on function public.puede_ver_evidencia_id(uuid) to authenticated;

alter table public.evidencia_participantes enable row level security;

drop policy if exists "evidencia_participantes_select_visible"
  on public.evidencia_participantes;
create policy "evidencia_participantes_select_visible"
on public.evidencia_participantes for select
to authenticated
using (
  joven_id = auth.uid()
  or public.evidencia_es_propia(evidencia_id)
  or public.puede_ver_evidencia_id(evidencia_id)
);

drop policy if exists "evidencia_participantes_insert_owner"
  on public.evidencia_participantes;
create policy "evidencia_participantes_insert_owner"
on public.evidencia_participantes for insert
to authenticated
with check (
  public.is_joven()
  and public.evidencia_es_propia(evidencia_id)
);

drop policy if exists "evidencia_participantes_delete_owner"
  on public.evidencia_participantes;
create policy "evidencia_participantes_delete_owner"
on public.evidencia_participantes for delete
to authenticated
using (public.evidencia_es_propia(evidencia_id));

grant select, insert, delete on public.evidencia_participantes to authenticated;
revoke all on public.evidencia_participantes from anon;

-- Una evidencia compartida debe poder leerse por sus participantes.
drop policy if exists "evidencias_select_own_or_adulto" on public.evidencias;
create policy "evidencias_select_own_or_adulto"
on public.evidencias for select
to authenticated
using (
  public.puede_ver_evidencia(joven_id)
  or exists (
    select 1
    from public.evidencia_participantes ep
    where ep.evidencia_id = evidencias.id
      and ep.joven_id = auth.uid()
  )
);

-- Los participantes también deben poder abrir los archivos compartidos.
drop policy if exists "evidencias_media_select_own_or_adulto" on storage.objects;
create policy "evidencias_media_select_own_or_adulto"
on storage.objects for select
to authenticated
using (
  bucket_id = 'evidencias-media'
  and exists (
    select 1
    from public.evidencias e
    where e.media_path = storage.objects.name
      and (
        public.puede_ver_evidencia(e.joven_id)
        or exists (
          select 1
          from public.evidencia_participantes ep
          where ep.evidencia_id = e.id
            and ep.joven_id = auth.uid()
        )
      )
  )
);

-- Miembros que el joven puede etiquetar según su unidad/patrulla/equipo.
drop function if exists public.miembros_etiquetables();
create function public.miembros_etiquetables()
returns table (
  id uuid,
  nombres text,
  apellidos text,
  subgrupo_id uuid,
  subgrupo_nombre text,
  unidad_id uuid,
  unidad_nombre text,
  es_mi_equipo boolean
)
language sql
stable
security definer
set search_path = public, auth
as $$
  with yo as (
    select p.id, p.rama, p.unidad_id, p.subgrupo_id
    from public.profiles p
    where p.id = auth.uid()
  )
  select
    p.id,
    p.nombres,
    p.apellidos,
    p.subgrupo_id,
    s.nombre,
    p.unidad_id,
    u.nombre,
    (p.subgrupo_id is not null and p.subgrupo_id = yo.subgrupo_id)
  from public.profiles p
  cross join yo
  left join public.subgrupos s on s.id = p.subgrupo_id
  left join public.unidades u on u.id = p.unidad_id
  where p.rol = 'joven'
    and p.activo
    and p.id <> yo.id
    and (
      (yo.rama = 'manada'
        and p.rama = 'manada'
        and p.unidad_id = yo.unidad_id)
      or (yo.rama = 'tropa'
        and yo.subgrupo_id is not null
        and p.rama = 'tropa'
        and p.subgrupo_id = yo.subgrupo_id)
      or (yo.rama = 'clan'
        and p.rama = 'clan'
        and (
          p.unidad_id = yo.unidad_id
          or (yo.subgrupo_id is not null and p.subgrupo_id = yo.subgrupo_id)
        ))
      or (yo.rama = 'comunidad'
        and p.rama = 'comunidad'
        and p.unidad_id = yo.unidad_id)
    )
  order by p.nombres, p.apellidos;
$$;

grant execute on function public.miembros_etiquetables() to authenticated;

comment on table public.evidencia_participantes is
  'Jóvenes para los que también cuenta una evidencia compartida.';
comment on function public.miembros_etiquetables() is
  'Miembros de la unidad, patrulla o equipo que el joven puede etiquetar.';

commit;
