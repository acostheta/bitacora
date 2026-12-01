-- Bitácora — Permitir varias evidencias por requisito
-- Cada fila de evidencias representa un archivo (foto o video).
-- Una prueba puede tener varias filas.

begin;

alter table public.evidencias
  drop constraint if exists evidencias_joven_prueba_unique;

create index if not exists evidencias_joven_prueba_idx
  on public.evidencias (joven_id, prueba_id);

commit;
