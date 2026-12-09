-- Bitácora — Insignias de Comunidad y ajustes de rutas de insignias
-- Las imágenes nuevas están en assets/insignias/.

begin;

update public.etapas
set insignia_asset = 'assets/insignias/comunidad/peregrino.png'
where rama = 'comunidad' and codigo = 'comunidad_peregrino';

update public.etapas
set insignia_asset = 'assets/insignias/comunidad/precursor.png'
where rama = 'comunidad' and codigo = 'comunidad_precursor';

update public.etapas
set insignia_asset = 'assets/insignias/comunidad/viajero.png'
where rama = 'comunidad' and codigo = 'comunidad_viajero';

update public.etapas
set insignia_asset = 'assets/insignias/comunidad/caminante_visionario.png'
where rama = 'comunidad' and codigo = 'comunidad_caminante_visionario';

-- Los archivos .jpeg fueron reemplazados por .png.
update public.etapas
set insignia_asset = 'assets/insignias/manada/lobo_saltarin.png'
where rama = 'manada' and codigo = 'manada_lobo_saltarin';

update public.etapas
set insignia_asset = 'assets/insignias/tropa/scout_bolivar.png'
where rama = 'tropa' and codigo = 'tropa_scout_bolivar';

commit;
