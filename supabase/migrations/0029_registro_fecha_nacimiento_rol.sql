-- Bitácora — Registro con fecha de nacimiento y tipo de cuenta
-- El formulario de Flutter envía fecha_nacimiento y rol (joven/adulto).
-- Los adultos no tienen pequeño equipo; los jóvenes sí.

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
  v_fecha_text text;
  v_fecha date;
  v_rol_text text;
  v_rol public.rol_usuario;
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
  v_unidad := null;
  v_equipo := null;
  v_staff := null;
  v_staff_equipo := null;

  v_email := lower(coalesce(new.email, new.id::text || '@pendiente.local'));
  v_nombres := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'nombres', '')), '');
  v_apellidos := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'apellidos', '')), '');
  v_fecha_text := nullif(
    btrim(coalesce(new.raw_user_meta_data ->> 'fecha_nacimiento', '')),
    ''
  );
  if v_fecha_text ~ '^\d{4}-\d{2}-\d{2}$' then
    begin
      v_fecha := v_fecha_text::date;
    exception when others then
      v_fecha := null;
    end;
  end if;

  v_rol_text := lower(
    btrim(coalesce(new.raw_user_meta_data ->> 'rol', 'joven'))
  );
  if v_rol_text not in ('joven', 'adulto') then
    v_rol_text := 'joven';
  end if;
  v_rol := v_rol_text::public.rol_usuario;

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

  if v_unidad_text is not null then
    select *
    into v_unidad
    from public.unidades
    where id::text = v_unidad_text
      and not es_staff;
  end if;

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

    if v_rol = 'joven' then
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
      v_equipo_asignado := null;
    end if;
  else
    select *
    into v_staff
    from public.unidades
    where es_staff
    limit 1;

    if v_rol = 'joven' then
      select *
      into v_staff_equipo
      from public.subgrupos
      where unidad_id = v_staff.id
        and es_sin_asignar
      limit 1;
      v_equipo_asignado := v_staff_equipo.id;
    else
      v_equipo_asignado := null;
    end if;

    v_unidad_asignada := v_staff.id;
    v_rama := null;
    v_activo := false;
  end if;

  if v_unidad_asignada is null then
    raise exception 'No hay unidad disponible para el registro';
  end if;

  if v_rol = 'joven' and v_equipo_asignado is null then
    raise exception 'No hay equipo disponible para el registro';
  end if;

  insert into public.profiles (
    id,
    nombres,
    apellidos,
    email,
    fecha_nacimiento,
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
    v_fecha,
    v_rol,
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
  'Crea el perfil con fecha de nacimiento y rol. Jóvenes con equipo; adultos sin equipo.';

commit;
