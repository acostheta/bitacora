-- Bitácora — Revertir el modelo acumulativo de Comunidad
-- Vuelve a la validación por cupos asignados: cada logro ocupa un lugar
-- de la etapa, aunque su fecha real aún esté pendiente.

begin;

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
  v_etapa_rama public.rama_scout;
  v_meta integer;
  v_asignados integer;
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

  select i.rama into v_indicador_rama
  from public.indicadores_logro i
  where i.id = new.indicador_id;

  if not found then
    raise exception 'El indicador no existe';
  end if;

  if v_rama is distinct from v_indicador_rama then
    raise exception 'El indicador no pertenece a la rama del joven';
  end if;

  select e.rama, e.indicadores_requeridos
  into v_etapa_rama, v_meta
  from public.etapas e
  where e.id = new.etapa_id;

  if not found or v_etapa_rama is distinct from v_rama then
    raise exception 'La etapa no pertenece a la rama del joven';
  end if;

  if v_meta <= 0 then
    raise exception 'La etapa no tiene meta de indicadores';
  end if;

  perform pg_advisory_xact_lock(
    hashtextextended(new.joven_id::text || ':' || new.etapa_id::text, 0)
  );

  select count(*) into v_asignados
  from public.logros_joven l
  where l.joven_id = new.joven_id
    and l.etapa_id = new.etapa_id
    and l.id is distinct from new.id;

  if v_asignados >= v_meta then
    raise exception 'La etapa ya tiene su meta de indicadores completa';
  end if;

  if auth.uid() is not null and auth.uid() <> new.joven_id then
    raise exception 'No puedes registrar logros para otro joven';
  end if;

  return new;
end;
$$;

comment on column public.logros_joven.etapa_id is
  'Etapa a la que el joven asignó el indicador.';

commit;
