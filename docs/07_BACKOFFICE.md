# 07 — Backoffice web

> Estado: implementado en `backoffice/` y validado contra el proyecto Supabase.
> Última actualización: 2026-12-04.

## 1. Qué es

Backoffice web para administradores, adultos y jóvenes líderes de Bitácora. Usa el **mismo proyecto Supabase** que la app Flutter: misma Auth, mismas tablas y mismas políticas RLS.

No reemplaza al joven: la app móvil sigue siendo el canal para subir evidencias. El backoffice es la herramienta de seguimiento y gestión.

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
│   ├── (panel)/
│   │   ├── unidades/         # unidades y pequeños equipos
│   │   ├── usuarios/         # listado, alta y ficha
│   │   ├── catalogo/
│   │   ├── evidencias/
│   │   └── auditoria/        # solo admin
│   ├── login/
│   └── sin-acceso/
├── features/
│   ├── unidades/
│   ├── usuarios/
│   ├── progreso/
│   ├── logros/
│   ├── ficha/
│   ├── evidencias/
│   └── auditoria/
└── lib/
    ├── auth/
    ├── supabase/
    └── types.ts
```

## 4. Arranque local

```powershell
python scripts/setup_backoffice_env.py

cd backoffice
npm install
npm run dev
```

Atajo desde la raíz: `.\scripts\run_backoffice.ps1`.

Abrir <http://localhost:3000>.

```powershell
npm run lint      # tsc --noEmit
npm test          # cálculo de progreso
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

## 5. Modelo de unidades

- `unidades`: instancia real con nombre y tipo (`manada`, `tropa`, `comunidad`, `clan`, `soporte`).
  - Puede haber **varias unidades del mismo tipo**.
  - El tipo no se cambia después de crear la unidad.
  - `soporte` se representa con `tipo = null` y `es_staff = true`; es única.
  - **Nombre visible = Tipo + Nombre**. El formulario pide solo el nombre:
    - `Moriche` en tipo Tropa se muestra como **Tropa Moriche**.
    - `Tipuro` en tipo Manada se muestra como **Manada Tipuro**.
  - El nombre puede repetirse entre unidades: `Moriche` puede existir en Tropa, Manada y Clan a la vez.
  - Cada unidad guarda **lugar**, **hora** y **día de reunión**; el día por defecto es sábado.
  - En el formulario de alta se elige primero la unidad y después el nombre.
  - Membresía: jóvenes registrados sobre la meta del tipo:
    - Manada 24, Tropa 32, Comunidad 24, Clan 12.
    - Soporte no tiene meta.
  - La tabla de unidades muestra nombre visible, ID corto, tipo, adultos, jóvenes, membresía y equipos.
  - Filtro por nombre/ID y tipo; orden por nombre, tipo, adultos, jóvenes o membresía.
  - Alta en `/unidades/nuevo`, edición en `/unidades/:id/editar`.
  - Eliminar exige escribir el nombre visible de la unidad (doble verificación) y solo se permite si no tiene miembros.
  - Al hacer clic en una fila se abre `/unidades/:id` con la información, usuarios y equipos.
  - El detalle muestra edad y etapa de adelanto de cada joven.
- `subgrupos` (en la UI: **pequeños equipos**):
  - Pertenecen a una unidad.
  - Cada unidad tiene un equipo **“Sin asignar”**, protegido.
  - Se gestionan y muestran solo en **Tropa** y **Comunidad**.
  - En Manada y Clan el detalle de la unidad no muestra pequeños equipos.
- `profiles`:
  - `unidad_id` obligatorio.
  - Jóvenes: `subgrupo_id` obligatorio.
  - Adultos: sin equipo.
  - Jóvenes de Tropa/Comunidad: `es_lider`.
- **Soporte**:
  - Unidad privada para perfiles sin rama (admin, cuentas pendientes).
  - Solo la ve el admin.
  - No aparece en el registro público ni en listados de adultos/líderes.
  - No se elimina desde la tabla; se muestra como “Protegida”.
- Al eliminar un equipo, sus jóvenes pasan al “Sin asignar” de la unidad.
- Una unidad con miembros no se elimina.

### Etiquetas de liderazgo

| Unidad | Líder |
|---|---|
| Tropa | Guía |
| Comunidad | Coordinador |
| Manada | No aplica |
| Clan | No aplica |

## 6. Roles y permisos

| Sección | Admin | Adulto | Joven líder |
|---|---|---|---|
| Inicio | Métricas globales | Su unidad | Su equipo |
| Unidades | CRUD; Soporte protegida | Su unidad, lectura y CRUD de equipos | Sin acceso |
| Usuarios | Todos, alta y edición total | Jóvenes de su unidad | Jóvenes de su equipo |
| Alta de usuarios | Sí | No | No |
| Estado y equipo del joven | Sí | Sí, su unidad | No |
| Unidad | Sí | No | No |
| Rol de liderazgo (Guía/Coordinador) | Sí | Sí, su unidad | No |
| Reset de contraseña | Sí | No | No |
| Catálogo | CRUD de etapas, pruebas e indicadores | Lectura | Lectura |
| Evidencias | Todas, solo lectura | Su unidad, solo lectura | Su equipo, solo lectura |
| Ficha del joven | Todas | Su unidad | Su equipo |
| Logros | Todos | Su unidad | Su equipo |
| Auditoría | Sí | No | No |

Reglas:

- El joven es el protagonista: no hay aprobación ni rechazo de evidencias.
- El admin lee evidencias, pero no las crea, edita ni elimina.
- El adulto no puede crear, editar ni eliminar evidencias.
- El líder es solo lectura.
- Un joven sin liderazgo no entra al backoffice.
- El adulto puede asignar el rol de liderazgo de los jóvenes de su unidad: Guía en Tropa o Coordinador en Comunidad. Ese joven pasa a ser joven líder y puede entrar al backoffice para ver su patrulla/equipo.
- En Manada y Clan no hay rol de liderazgo.
- La vista Jóvenes del panel adulto no muestra la columna Alta.
- Comunidad ahora tiene etapas e indicadores de logro; su avance se mide con logros.

## 7. Flujos principales

### Alta de unidad

1. Admin entra a **Unidades → Nueva unidad**.
2. Elige primero la unidad (Manada, Tropa, Comunidad, Clan o Soporte) y luego el nombre.
3. Completa lugar, hora y día de reunión (sábado por defecto).
4. El trigger de base crea el equipo “Sin asignar”.
5. Se registra en auditoría.

### Listado y detalle de unidades

- La tabla permite filtrar, ordenar, crear, editar y eliminar.
- El detalle muestra ID, tipo, nombre, adultos, jóvenes, membresía, equipos y usuarios.
- La tabla de usuarios es informativa; la asignación de usuarios se hace desde la ficha de cada usuario.
- Los equipos siguen gestionándose desde el detalle de la unidad.

### Alta de usuario

1. Admin entra a **Usuarios → Nuevo usuario**.
2. Se crea la cuenta en Supabase Auth con `email_confirm: true`.
3. Se asigna rol, unidad, equipo y liderazgo.
4. El trigger sincroniza `rama` desde la unidad.
5. Si falla la actualización del perfil, se elimina la cuenta de Auth.
6. Se registra en auditoría.

La contraseña es temporal y se comparte por un canal seguro.

### Alta de joven por auto-registro

1. La app Flutter llama a `unidades_registro()`.
2. Muestra unidades y equipos reales, incluido “Sin asignar”.
3. El joven elige unidad y equipo.
4. `handle_new_user` valida y crea el perfil activo con `rama` derivada.
5. Si no manda unidad válida, cae en Staff inactivo.

### Evidencias

- Admin: todas las unidades.
- Adulto: su unidad.
- Líder: su equipo.
- Bucket privado con URLs firmadas de corta duración.
- Solo lectura para los tres roles del backoffice.

### Catálogo e indicadores

- Admin: CRUD de etapas, pruebas e indicadores de logro.
- Adulto y líder: lectura.
- Los indicadores se agrupan por área y orden dentro de la etapa.
- No se puede eliminar un indicador con logros de jóvenes asociados.
- Comunidad usa indicadores; Manada, Tropa y Clan combinan pruebas/actividades con logros.

### Reportes CSV

- **Usuarios**: admin exporta todos; adulto su unidad; líder su equipo.
- **Ficha**: exporta adelanto, cuotas de Clan, actividades y logros del joven.
- Columnas incluyen unidad, equipo, liderazgo, estado, evidencias y avance.
- Las rutas respetan el mismo alcance que la UI.

### Ficha del joven

Es la pantalla principal de seguimiento.

- La ficha se divide en dos pestañas: **Adelanto básico** e **Indicadores de Logro**.
- Datos de unidad, equipo y liderazgo.
- Adelanto básico: resumen, filtros por etapa, prueba/actividad y tipo de archivo, y pruebas/actividades con evidencias agrupadas y miniaturas.
- Indicadores de Logro: logros por etapa y área, con indicadores cumplidos y pendientes.
- Comunidad no tiene Adelanto básico: su pestaña Adelanto básico muestra un aviso que lleva a Indicadores de Logro.
- `/usuarios/:id/progreso` redirige a `/usuarios/:id/ficha`.

## 8. Seguridad

- La sesión se verifica una sola vez con `getClaims()` en `proxy.ts` (verificación local del JWT).
- El `sub` verificado viaja en el header interno `x-bitacora-user-id`; el layout solo carga el perfil.
- Un cliente no puede inyectar ese header: el proxy siempre lo pisa.
- Todas las consultas usan el JWT del usuario; RLS aplica siempre.
- `service_role` se usa solo para:
  - crear/eliminar usuarios de Auth,
  - cambiar emails y contraseñas,
  - registrar auditoría,
  - contar evidencias antes de borrar catálogo.
- Las Server Actions revalidan el rol.
- Zod valida los formularios en el servidor.
- `unidades_registro()` es la única lectura pública: nombres de unidades/equipos, sin miembros.
- Staff está excluida de la RLS de no-admin.

### Rendimiento y caché

- Catálogo (etapas, pruebas, actividades de Clan, indicadores) se cachea con `unstable_cache` y el tag `catalogo` (5 minutos).
- Unidades y equipos se cachean con el tag `unidades` (5 minutos); el filtrado por rol se hace después de leer la caché.
- Las acciones llaman a `updateTag("catalogo")` o `updateTag("unidades")` para invalidar de inmediato.
- Los perfiles y datos por joven no se cachean entre peticiones: cambian seguido y dependen de RLS.
- Cada grupo de rutas tiene `loading.tsx` con esqueletos para que la navegación se sienta inmediata.

## 9. Migraciones

| Migración | Contenido |
|---|---|
| `0011_admin_audit.sql` | Auditoría |
| `0012_adulto_gestion_jovenes.sql` | Gestión de jóvenes por adulto |
| `0013_catalogo_delete_guards.sql` | Guardas de borrado |
| `0014_self_signup_rama.sql` | Registro por rama (legado) |
| `0015_admin_evidencias.sql` | Admin lee evidencias |
| `0016`–`0019` | Indicadores de logro y etapas de Comunidad |
| `0020_unidades_equipos.sql` | Unidades, equipos, Staff, RLS por unidad/equipo |
| `0021_self_signup_unidad.sql` | Registro con unidad/equipo y RPC público |
| `0022_fechas_metas.sql` | Fechas meta/reales de logros y metas de Clan |
| `0023_evidencias_compartidas.sql` | Etiquetas de participantes en evidencias y RLS de lectura compartida |
| `0024_indicadores_por_unidad.sql` | Catálogo único de indicadores por unidad, metas por etapa y asignación por joven |
| `0025_unidades_nombre_duplicado.sql` | Permite repetir el nombre de unidad entre tipos |
| `0026_unidades_reunion.sql` | Lugar, hora y día de reunión de la unidad |
| `0030_adulto_edita_rol_lider.sql` | El adulto puede cambiar el rol de liderazgo de los jóvenes de su unidad |

Aplicar:

```powershell
python scripts/apply_supabase_api.py
```

## 10. Verificación realizada

- `npm run lint`, `npm test`, `npm run build`.
- `flutter analyze` y `flutter test`.
- Login de admin, adulto, guía y rechazo de joven sin liderazgo.
- Admin ve Staff; adulto y líder no.
- Adulto ve solo su unidad; líder solo su equipo.
- Crear unidad y equipo; el equipo “Sin asignar” se crea solo.
- CRUD de unidades desde tabla, con filtro, orden y doble confirmación.
- Detalle de unidad con adultos, jóvenes, membresía y usuarios.
- Borrar equipo reasigna a “Sin asignar”.
- Unidad con miembros no se elimina.
- Crear joven con unidad, equipo y liderazgo.
- Líder en Manada rechazado.
- Ficha de Tropa, Clan y Comunidad con logros.
- RPC de registro sin exponer Staff.
- Auto-registro con unidad/equipo y fallback a Staff.
- RLS de evidencias y Storage por unidad/equipo.
- CRUD de indicadores de logro desde el catálogo.
- Exportación CSV de usuarios y ficha por rol.

## 11. Limitaciones

- El tipo de unidad es inmutable.
- El líder no puede editar usuarios ni equipos.
- No hay borrado de usuarios: se desactivan.
- No hay reportes PDF; solo CSV.
- No hay exportación masiva de fichas por unidad; se exporta por joven.

## 12. Problemas frecuentes

| Síntoma | Causa | Solución |
|---|---|---|
| Hydration mismatch con `__processed_<uuid>__` en `<body>` | Extensión del navegador que inyecta atributos antes de hidratar | Ya está `suppressHydrationWarning` en `<html>` y `<body>`; probar en incógnito si persiste |
| Redirige a `/login` en bucle | Cookies de sesión inválidas o reloj desfasado | Cerrar sesión y borrar cookies de `localhost` |
| “La tabla de auditoría no existe” | Migración 0011 sin aplicar | `python scripts/apply_supabase_api.py` |
| El adulto no puede guardar equipo | El equipo no pertenece a su unidad | Revisar unidad/equipo en la ficha |
