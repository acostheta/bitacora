-- Bitácora — El adulto puede asignar el rol de liderazgo de los jóvenes de su unidad
-- Permite cambiar es_lider (Guía en Tropa, Coordinador en Comunidad) sin tocar
-- rol, unidad, rama ni email.

begin;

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

  -- El adulto puede gestionar jóvenes de su unidad: nombres, equipo, estado y rol de liderazgo.
  if public.is_adulto()
     and old.rol = 'joven'
     and old.unidad_id = public.current_unidad()
     and new.rol = old.rol
     and new.unidad_id is not distinct from old.unidad_id
     and new.rama is not distinct from old.rama
     and new.email is not distinct from old.email then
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

comment on function public.proteger_campos_profile() is
  'Protege rol, unidad, rama y email. El adulto puede cambiar equipo, estado y liderazgo de jóvenes de su unidad.';

commit;
