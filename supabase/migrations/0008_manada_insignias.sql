-- Bitácora — Insignias de Manada extraídas de los PDFs
-- Se guardan como assets locales y se referencian desde etapas.

begin;

update public.etapas
set insignia_asset = 'assets/insignias/manada/lobato.jpeg'
where rama = 'manada' and codigo = 'manada_lobato';

update public.etapas
set insignia_asset = 'assets/insignias/manada/huella_fresca.jpeg'
where rama = 'manada' and codigo = 'manada_huella_fresca';

update public.etapas
set insignia_asset = 'assets/insignias/manada/huella_alerta.jpeg'
where rama = 'manada' and codigo = 'manada_huella_alerta';

update public.etapas
set insignia_asset = 'assets/insignias/manada/huella_agil.jpeg'
where rama = 'manada' and codigo = 'manada_huella_agil';

update public.etapas
set insignia_asset = 'assets/insignias/manada/huella_libre.jpeg'
where rama = 'manada' and codigo = 'manada_huella_libre';

update public.etapas
set insignia_asset = 'assets/insignias/manada/lobo_saltarin.jpeg'
where rama = 'manada' and codigo = 'manada_lobo_saltarin';

commit;
