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
