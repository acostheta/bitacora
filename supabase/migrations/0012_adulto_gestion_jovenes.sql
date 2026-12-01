-- Bitácora — Gestión de jóvenes por parte del adulto
-- Permite al adulto activar/desactivar y asignar subgrupo a jóvenes de su rama.
-- El rol, la rama, el email y el estado de la propia cuenta siguen protegidos.

create or replace function public.proteger_campos_profile()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  -- Service role o procesos internos sin sesión pueden administrar todo.
  if auth.uid() is null or public.is_admin() then
    return new;
  end if;

  -- Un adulto puede gestionar jóvenes de su rama: nombres, subgrupo y estado.
  -- No puede cambiar el rol, la rama ni el email.
  if public.is_adulto()
     and old.rol = 'joven'
     and old.rama is not null
     and old.rama = public.current_rama()
     and new.rol = old.rol
     and new.rama is not distinct from old.rama
     and new.email is not distinct from old.email then
    return new;
  end if;

  if old.rol is distinct from new.rol
     or old.rama is distinct from new.rama
     or old.subgrupo_id is distinct from new.subgrupo_id
     or old.activo is distinct from new.activo
     or old.email is distinct from new.email then
    raise exception 'No tienes permiso para modificar rol, rama, subgrupo, estado o email';
  end if;

  return new;
end;
$$;

comment on function public.proteger_campos_profile() is
  'Protege rol, rama, email y estado. El adulto solo puede gestionar jóvenes de su rama.';
