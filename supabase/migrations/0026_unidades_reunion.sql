-- Bitácora — Datos de reunión de la unidad
-- Lugar, hora y día habitual de reunión.

begin;

do $$
begin
  if not exists (select 1 from pg_type where typname = 'dia_semana') then
    create type public.dia_semana as enum (
      'lunes',
      'martes',
      'miercoles',
      'jueves',
      'viernes',
      'sabado',
      'domingo'
    );
  end if;
end;
$$;

alter table public.unidades
  add column if not exists lugar_reunion text,
  add column if not exists hora_reunion time,
  add column if not exists dia_reunion public.dia_semana not null default 'sabado';

comment on column public.unidades.lugar_reunion is
  'Lugar habitual de reunión de la unidad.';
comment on column public.unidades.hora_reunion is
  'Hora habitual de reunión de la unidad.';
comment on column public.unidades.dia_reunion is
  'Día habitual de reunión de la unidad.';

commit;
