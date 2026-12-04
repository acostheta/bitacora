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
