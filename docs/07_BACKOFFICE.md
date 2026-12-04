# 07 — Backoffice web

> Estado: implementado en `backoffice/` y validado contra el proyecto Supabase.
> Última actualización: 2026-12-01.

## 1. Qué es

Backoffice web para administradores y adultos de Bitácora. Usa el **mismo proyecto Supabase** que la app Flutter: misma Auth, mismas tablas y mismas políticas RLS.

No reemplaza al joven: la app móvil sigue siendo el canal para subir evidencias. El backoffice es la herramienta operativa de adultos y administradores.

## 2. Stack

| Capa | Tecnología |
|---|---|
| Framework | Next.js 16 (App Router) |
| Lenguaje | TypeScript estricto |
| Estilos | Tailwind CSS 4 |
| Auth y datos | `@supabase/ssr` + `@supabase/supabase-js` |
| Validación | Zod |
| Iconos | `lucide-react` |
| Sesión | Cookies HTTP-only gestionadas por `@supabase/ssr` |

No usa `service_role` en el navegador. Las operaciones privilegiadas viven en Server Actions.

## 3. Estructura

```text
backoffice/
├── app/
│   ├── (panel)/              # layout con guard por rol
│   │   ├── usuarios/         # listado, alta y ficha
│   │   ├── subgrupos/
│   │   ├── catalogo/
│   │   ├── evidencias/       # solo adulto
│   │   └── auditoria/        # solo admin
│   ├── login/
│   └── sin-acceso/
├── components/
│   ├── layout/
│   └── ui/
├── features/
│   ├── usuarios/
│   ├── subgrupos/
│   ├── catalogo/
│   ├── evidencias/
│   └── auditoria/
├── lib/
│   ├── auth/
│   ├── supabase/
│   │   ├── browser.ts
│   │   ├── server.ts
│   │   └── admin.ts          # service_role + server-only
│   ├── errors.ts
│   ├── nav.ts
│   ├── types.ts
│   └── utils.ts
└── proxy.ts                  # refresh de sesión y guard de rutas
```

## 4. Arranque local

```powershell
# 1. Genera backoffice/.env.local desde el .env de la raíz
python scripts/setup_backoffice_env.py

# 2. Instala y levanta
cd backoffice
npm install
npm run dev
```

Atajo desde la raíz:

```powershell
.\scripts\run_backoffice.ps1
```

Abrir <http://localhost:3000>.

Comandos:

```powershell
npm run lint      # tsc --noEmit
npm test          # tests del cálculo de progreso
npm run build
npm start
```

Variables en `backoffice/.env.local` (ignorado por Git):

```text
NEXT_PUBLIC_SUPABASE_URL
NEXT_PUBLIC_SUPABASE_ANON_KEY
SUPABASE_SERVICE_ROLE_KEY
```

`SUPABASE_SERVICE_ROLE_KEY` no lleva prefijo `NEXT_PUBLIC_` y solo se importa desde `lib/supabase/admin.ts`, que declara `import "server-only"`.

## 5. Roles y permisos

| Sección | Admin | Adulto |
|---|---|---|
| Inicio | Métricas globales | Métricas de su rama |
| Usuarios | Todos, alta y edición total | Solo jóvenes de su rama |
| Alta de usuarios | Sí | No |
| Estado y subgrupo del joven | Sí | Sí, solo jóvenes de su rama |
| Rol, rama y email | Sí | No |
| Reset de contraseña | Sí | No |
| Subgrupos | CRUD total | CRUD de su rama |
| Catálogo | CRUD de Manada, Tropa y Clan | Lectura de su rama |
| Evidencias | Lectura de todas las ramas | Lectura de su rama |
| Ficha del joven | Sí, todas las ramas | Sí, solo jóvenes de su rama |
| Auditoría | Sí | No |

Reglas que se mantienen del producto:

- El joven es el protagonista: no hay aprobación ni rechazo de evidencias.
- El admin lee evidencias de todas las ramas, pero no las crea, edita ni elimina.
- El adulto no puede crear, editar ni eliminar evidencias.
- Un adulto de Comunidad no tiene catálogo ni subgrupos.

## 6. Flujos principales

### Alta de usuario

1. El admin entra a **Usuarios → Nuevo usuario**.
2. Se crea la cuenta en Supabase Auth con `email_confirm: true`.
3. Se actualiza el perfil con rol, rama, subgrupo y estado.
4. Si falla la actualización del perfil, se elimina la cuenta de Auth para no dejar usuarios huérfanos.
5. Se registra la acción en `admin_audit_log`.

La contraseña es temporal y se comparte por un canal seguro. El usuario puede cambiarla desde la app.

### Reset de contraseña

El admin asigna una nueva contraseña temporal desde la ficha del usuario mediante la Admin API. La contraseña no se guarda en auditoría.

### Gestión del adulto

El adulto puede activar/desactivar jóvenes de su rama y asignarles patrulla o equipo. El cambio se valida con RLS y con el trigger `proteger_campos_profile`, modificado en la migración `0012`.

### Evidencias

- Admin: ve todas las ramas, con filtro por rama, joven y tipo de archivo.
- Adulto: ve solo los jóvenes de su rama.
- Las fotos y videos se leen desde el bucket privado `evidencias-media`.
- El servidor genera URLs firmadas de corta duración (120 s en listados, 300 s en detalle).
- El visor es de solo lectura para ambos roles.

### Ficha unificada del joven

- Admin y adulto entran desde el listado (**Ficha**) o desde el perfil (**Ver ficha**).
- El adulto solo ve jóvenes de su rama; el admin ve todos.
- Reúne en una sola pantalla:
  - Resumen: etapa actual, etapas completas, avance, evidencias y última evidencia.
  - Progreso por etapa, grupo y prueba, con la misma regla de Flutter.
  - Fotos y videos agrupados por prueba o actividad, con miniaturas y enlace al visor.
  - Filtros por etapa, prueba/actividad y tipo de archivo.
- Manada y Tropa: básicas + opcionales requeridas por grupo (`grupo_minimo`). Las opcionales completadas se topan al mínimo.
- Clan: cuotas de básicas, opcionales y personales por etapa. Cada actividad cuenta una vez aunque tenga varias evidencias.
- La ruta vieja `/usuarios/:id/progreso` redirige a `/usuarios/:id/ficha`.
- La lógica vive en `features/progreso/domain.ts` y tiene tests con `node:test`.

### Catálogo

- Admin: crea y edita etapas, pruebas y cuotas de Clan.
- Adulto: solo lectura de su rama.
- Antes de borrar una etapa o prueba se cuentan las evidencias asociadas con `service_role`.
- La migración `0013` cambia los FK de evidencias a `ON DELETE RESTRICT` como segunda barrera.
- Las etapas con evidencias no se eliminan; el backoffice muestra el motivo.

## 7. Seguridad

- La sesión se refresca en `proxy.ts`; el guard real por rol está en el layout del panel.
- Todas las consultas usan el JWT del usuario, por lo que RLS sigue aplicando.
- `service_role` se usa solo para:
  - crear/eliminar usuarios de Auth,
  - cambiar emails y contraseñas,
  - registrar auditoría,
  - contar evidencias antes de un borrado de catálogo.
- Las Server Actions vuelven a validar el rol; no confían en el cliente.
- Zod valida todos los formularios en el servidor.
- Los errores de base se traducen a mensajes en español sin exponer detalles técnicos.
- `.env.local` está ignorado por el `.gitignore` de la raíz.

## 8. Migraciones

| Migración | Contenido |
|---|---|
| `0011_admin_audit.sql` | Tabla `admin_audit_log`, RLS de lectura para admin |
| `0012_adulto_gestion_jovenes.sql` | El adulto puede cambiar estado y subgrupo de jóvenes de su rama |
| `0013_catalogo_delete_guards.sql` | FKs de evidencias con `ON DELETE RESTRICT` |
| `0014_self_signup_rama.sql` | Registro autónomo con rama y activación por email |
| `0015_admin_evidencias.sql` | El admin lee evidencias de todas las ramas; storage incluido |

Aplicar:

```powershell
python scripts/apply_supabase_api.py
```

El script reaplica todas las migraciones; las nuevas son idempotentes.

## 9. Verificación realizada

- `npm run lint` y `npm run build` sin errores.
- Login real de admin y adulto; rechazo de una cuenta de joven.
- Acceso a todas las pantallas con sesiones reales.
- Admin con acceso a `/evidencias` de todas las ramas y sin permiso de escritura.
- Adulto bloqueado de `/auditoria` y del alta de usuarios.
- Adulto bloqueado de la ficha y las evidencias de otra rama.
- Consultas con RLS verificadas por API.
- URLs firmadas de evidencias.
- Alta de usuario de punta a punta y limpieza del usuario de prueba.
- Actualización de un joven por parte del adulto.
- Registro y lectura de auditoría.
- Ficha unificada de Tropa y Clan con sesiones reales, filtros por etapa/prueba/actividad y bloqueo entre ramas.
- Filtro por subgrupo en el listado de usuarios.
- `npm test` con 4 pruebas del cálculo de progreso.

## 10. Limitaciones y próximos pasos

- No hay exportación de progreso (CSV/PDF) ni reportes por rama.
- No hay borrado de usuarios: se desactivan para no perder evidencias.
- El catálogo de Clan se edita por etapa y cuotas; las 204 actividades se muestran en solo lectura.
- No hay despliegue configurado. Cuando se publique, usar variables de entorno del servidor y no exponer `service_role`.
- No hay suite de tests automatizados en el repo; la validación actual fue por build y pruebas de humo contra Supabase.
- El panel de Flutter para adulto/admin sigue fuera de alcance: el backoffice es la vía web.

## 11. Problemas frecuentes

| Síntoma | Causa probable | Solución |
|---|---|---|
| “Falta la variable de entorno…” | No existe `backoffice/.env.local` | `python scripts/setup_backoffice_env.py` |
| Redirige a `/login` en bucle | Cookies de sesión inválidas o reloj desfasado | Cerrar sesión, borrar cookies de `localhost` |
| “No tenés permiso para esta acción” | RLS o rol insuficiente | Revisar rol, rama y `activo` del perfil |
| “La tabla de auditoría todavía no existe” | Migración 0011 sin aplicar | `python scripts/apply_supabase_api.py` |
| El adulto no puede guardar estado/subgrupo | Migración 0012 sin aplicar | `python scripts/apply_supabase_api.py` |
