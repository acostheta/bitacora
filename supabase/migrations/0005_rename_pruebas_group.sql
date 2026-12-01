-- Bitácora — Renombrar el grupo de Aventurero
-- De "Requisitos de la etapa" a "Pruebas de la etapa".

begin;

update public.pruebas
set grupo = 'Pruebas de la etapa'
where grupo = 'Requisitos de la etapa';

commit;
