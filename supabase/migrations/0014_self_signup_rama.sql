-- Bitácora — Registro autónomo con rama
-- El joven elige su rama al crear la cuenta y queda activo al confirmar el correo.
-- Si el registro no trae rama (por ejemplo, altas del backoffice), el perfil
-- sigue inactivo y sin rama hasta que un admin lo complete.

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
  v_rama_text text;
  v_rama public.rama_scout;
  v_activo boolean;
begin
  v_email := lower(coalesce(new.email, new.id::text || '@pendiente.local'));
  v_nombres := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'nombres', '')), '');
  v_apellidos := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'apellidos', '')), '');
  v_rama_text := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'rama', '')), '');

  if v_rama_text is not null then
    if v_rama_text not in ('manada', 'tropa', 'clan') then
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

commit;
