-- Bitácora — Lectura del catálogo entre ramas
-- Un joven de Tropa puede previsualizar Manada/Clan sin poder escribir evidencias
-- en esas ramas. Las políticas de evidencias y los triggers siguen restringiendo
-- la escritura a la rama del perfil.

begin;

drop policy if exists "pruebas_select_catalog_ramas" on public.pruebas;

create policy "pruebas_select_catalog_ramas"
on public.pruebas for select
to authenticated
using (
  public.is_admin()
  or public.current_rama() in ('manada', 'tropa', 'clan')
);

commit;
