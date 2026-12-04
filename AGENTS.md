# AGENTS.md — Bitácora

## Contexto

Bitácora es una app Flutter para el Adelanto Progresivo Scout de la ASV. Cubre jóvenes de Manada, Tropa, Comunidad y Clan, con auth por email/contraseña, catálogo, indicadores de logro, subida de evidencias y perfil editable.

El repo también incluye `backoffice/`: una app web Next.js + TypeScript para administradores, adultos y jóvenes líderes, conectada al mismo proyecto Supabase.

Modelo de pertenencia: `unidades` (varias por rama), `subgrupos` como pequeños equipos, `profiles.unidad_id` obligatorio, `profiles.subgrupo_id` obligatorio para jóvenes y `es_lider` para guías/coordinadores. Staff es una unidad privada para perfiles sin rama, visible solo para admin.

## Fuentes de verdad

Leer antes de trabajar:

1. `docs/00_RESUMEN.md`
2. `docs/03_REGLAS_DE_NEGOCIO_Y_CATALOGO.md`
3. `docs/04_PLAN_DE_IMPLEMENTACION.md`
4. `docs/02_BASE_DE_DATOS_Y_RLS.md`

## Alcance actual

- Roles: `admin`, `adulto`, `joven`.
- Rama activa: `tropa`.
- Catálogo: Aventurero, Explorador y Pionero.
- Evidencia = prueba cumplida.
- Sin aprobación, sin feed, sin posts.
- Adulto y admin: pantalla “en construcción”.

## Comandos

```powershell
flutter pub get
flutter analyze
flutter test
dart format .
flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
supabase db push
supabase test db

# Backoffice
python scripts/setup_backoffice_env.py
cd backoffice
npm install
npm run dev
npm run lint
npm run build
```

## Convenciones

- Feature-First.
- Riverpod para estado.
- `go_router` para navegación.
- Modelos con `fromJson`, `toJson` y `copyWith`.
- Enums con `fromDb`, `toDb` y `label`.
- Textos de UI en español.
- Fechas UTC en base.
- Sin lógica de negocio en widgets.

## Prohibido

- Poner `service_role` en Flutter, en el cliente del backoffice o en Git.
- Desactivar RLS.
- Crear tablas de posts/feed sin actualizar el alcance.
- Permitir que un joven vea evidencias ajenas.
- Permitir que un adulto edite evidencias.
- Permitir que admin edite o elimine evidencias.
- Permitir que un joven sin liderazgo entre al backoffice.
- Exponer la unidad Staff a adultos o líderes.
- Crear jóvenes sin unidad o sin pequeño equipo.
- Permitir equipos sin unidad o equipos de otra unidad.
- Modificar archivos de `binarios/`.
- Commitear `.env`, `.env.local` o `backoffice/.env.local`.
- Usar `service_role` fuera de `backoffice/lib/supabase/admin.ts`.

## Agentes

Ver `docs/05_ARQUITECTURA_IA.md` y `.opencode/agents/`.
