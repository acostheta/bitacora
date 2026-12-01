-- Bitácora — Guardas de borrado del catálogo
-- Una etapa, prueba o actividad con evidencias no se puede eliminar.
-- Evita perder evidencias por un DELETE en cascada y deja archivos huérfanos.

begin;

-- Evidencias de Manada/Tropa.
alter table public.evidencias
  drop constraint if exists evidencias_prueba_id_fkey;
alter table public.evidencias
  add constraint evidencias_prueba_id_fkey
  foreign key (prueba_id) references public.pruebas (id) on delete restrict;

-- Evidencias de Clan.
alter table public.evidencias
  drop constraint if exists evidencias_clan_etapa_id_fkey;
alter table public.evidencias
  add constraint evidencias_clan_etapa_id_fkey
  foreign key (clan_etapa_id) references public.etapas (id) on delete restrict;

alter table public.evidencias
  drop constraint if exists evidencias_clan_actividad_id_fkey;
alter table public.evidencias
  add constraint evidencias_clan_actividad_id_fkey
  foreign key (clan_actividad_id) references public.clan_actividades (id) on delete restrict;

alter table public.evidencias
  drop constraint if exists evidencias_clan_personal_id_fkey;
alter table public.evidencias
  add constraint evidencias_clan_personal_id_fkey
  foreign key (clan_personal_id) references public.clan_actividades_personales (id) on delete restrict;

-- Las actividades personales tampoco deben desaparecer si ya tienen evidencia.
alter table public.clan_actividades_personales
  drop constraint if exists clan_actividades_personales_etapa_id_fkey;
alter table public.clan_actividades_personales
  add constraint clan_actividades_personales_etapa_id_fkey
  foreign key (etapa_id) references public.etapas (id) on delete restrict;

commit;
