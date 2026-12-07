-- Bitácora — Ilustraciones de las etapas de Clan
-- Extraídas del Plan de Adelanto Progresivo de Clan (PDF oficial).

begin;

update public.etapas
set insignia_asset = 'assets/insignias/clan/precursor.png'
where rama = 'clan' and codigo = 'clan_precursor';

update public.etapas
set insignia_asset = 'assets/insignias/clan/expedicionario.png'
where rama = 'clan' and codigo = 'clan_expedicionario';

update public.etapas
set insignia_asset = 'assets/insignias/clan/descubridor.png'
where rama = 'clan' and codigo = 'clan_descubridor';

update public.etapas
set insignia_asset = 'assets/insignias/clan/fundador.png'
where rama = 'clan' and codigo = 'clan_fundador';

update public.etapas
set insignia_asset = 'assets/insignias/clan/rover_ciudadano.png'
where rama = 'clan' and codigo = 'clan_rover_ciudadano';

commit;
