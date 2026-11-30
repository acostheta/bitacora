# AGENTS.md — Bitácora

## Contexto

Bitácora es una app Flutter para el Adelanto Progresivo Scout de la ASV. El MVP actual cubre solo jóvenes de la rama **Tropa**, con auth por email/contraseña, catálogo de 3 etapas, subida de evidencias y perfil editable.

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

- Poner `service_role` en Flutter o en Git.
- Desactivar RLS.
- Crear tablas de posts/feed sin actualizar el alcance.
- Permitir que un joven vea evidencias ajenas.
- Permitir que un adulto edite evidencias.
- Permitir que admin navegue evidencias.
- Crear catálogo para `comunidad`.
- Modificar archivos de `binarios/`.
- Commitear `.env`.

## Agentes

Ver `docs/05_ARQUITECTURA_IA.md` y `.opencode/agents/`.
