# Bitácora

Aplicación Flutter para el seguimiento del **Adelanto Progresivo Scout** de la Asociación de Scouts de Venezuela.

El MVP está enfocado en **jóvenes de la rama Tropa**: consulta de etapas, grupos de pruebas, subida de evidencias y perfil editable.

## Estado

- Sprint 1 completado: documentación, esquema SQL/RLS, seed de Tropa, estructura Flutter y modelos base.
- Sprint 2 completado: login, sesión, perfil, cambio de contraseña y guardas por rol.
- Supabase aplicado: 10 etapas y 217 pruebas (Tropa 4/117 + Manada 6/100), usuarios demo y RLS verificado.
- Sprint 3 completado: Inicio, Mi ruta con Scout de Bolívar, swipe entre pruebas y evidencias con varias fotos/videos.
- Próximo: Sprint 4, pulido, panel adulto y build.

## Stack

- Flutter + Riverpod + go_router.
- Supabase: PostgreSQL, Auth, Storage y RLS.
- `image_picker`, `video_player`, `chewie`, `cached_network_image`.

## Alcance actual

- Roles: `admin`, `adulto`, `joven`.
- Rama activa: `tropa`.
- Catálogo visible en la app: Aventurero, Explorador, Pionero y Scout de Bolívar.
- Catálogo de Manada: cargado y conectado a Inicio/Mi ruta desde el selector de rama.
- Catálogo de Clan: pendiente de modelo y carga.
- Subir evidencia = prueba cumplida.
- Sin aprobación de evidencias.
- Sin feed social.
- Adulto y admin: pantalla “en construcción”.

## Documentación

- [Resumen](docs/00_RESUMEN.md)
- [Arquitectura y stack](docs/01_ARQUITECTURA_Y_STACK.md)
- [Base de datos y RLS](docs/02_BASE_DE_DATOS_Y_RLS.md)
- [Reglas de negocio y catálogo](docs/03_REGLAS_DE_NEGOCIO_Y_CATALOGO.md)
- [Plan de implementación](docs/04_PLAN_DE_IMPLEMENTACION.md)
- [Arquitectura de IA](docs/05_ARQUITECTURA_IA.md)
- [Handoff para nuevo chat](docs/06_HANDOFF.md)
- [Adelanto Básico — Tropa](docs/adelanto-basico-tropa.md)

## Configuración

1. Copiar `.env.example` a `.env` y completar las claves.
2. Ejecutar:

```powershell
flutter pub get
.\scripts\run_dev.ps1
```

O manualmente:

```powershell
flutter run `
  --dart-define=SUPABASE_URL=https://<ref>.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=<anon-key>
```

## Supabase

```powershell
supabase link --project-ref <ref>
supabase db push
supabase test db
python scripts/seed_demo_users.py
```

O con el helper que lee `.env`:

```powershell
.\scripts\apply_supabase.ps1
```

Requiere `SUPABASE_ACCESS_TOKEN` o `SUPABASE_DB_PASSWORD` en `.env`.

### Alternativa sin token

Si no querés crear un token ni pasar la contraseña de la base:

```powershell
.\scripts\copy_apply_sql.ps1
```

Copia `supabase/apply_all.sql` al portapapeles y abre el SQL Editor del proyecto. Pegá el SQL, ejecutá **Run** y listo.

## Usuarios demo

| Rol | Email | Contraseña |
|---|---|---|
| Joven Tropa | `joven.tropa@bitacora.dev` | `Bitacora123!` |
| Adulto | `adulto@bitacora.dev` | `Bitacora123!` |
| Admin | `admin@bitacora.dev` | `Bitacora123!` |

## Licencia

MIT.
