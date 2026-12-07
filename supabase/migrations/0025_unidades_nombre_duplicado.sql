-- Bitácora — Nombres de unidad repetibles entre tipos
-- Permite que existan, por ejemplo, "Tropa Moriche", "Manada Moriche" y
-- "Clan Moriche". El nombre visible incluye el tipo, así que no se confunden.

begin;

drop index if exists public.unidades_nombre_unique;

commit;
