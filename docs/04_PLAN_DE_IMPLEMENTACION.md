# 04 — Plan de implementación

## Estado general

- **Sprint actual:** Sprint 3 completado. Próximo: Sprint 4 (pulido, panel adulto y build).
- **Rama activa:** Tropa, con 4 slides incluyendo Scout de Bolívar.
- **Rol activo:** joven.
- **Feed social:** diferido.
- **Panel adulto/admin:** diferido.

## Sprint 1 — Setup, documentación, SQL/RLS y modelos

### Repositorio

- [x] Inicializar Git con rama `main`.
- [x] Agregar `.gitignore` para `.env`, `supabase/.temp/` y `/binarios/`.
- [x] Crear licencia MIT.
- [x] Crear repositorio público `acostheta/bitacora`.
- [x] Configurar `origin` y hacer el primer push.

### Documentación

- [x] `docs/00_RESUMEN.md`.
- [x] `docs/01_ARQUITECTURA_Y_STACK.md`.
- [x] `docs/02_BASE_DE_DATOS_Y_RLS.md`.
- [x] `docs/03_REGLAS_DE_NEGOCIO_Y_CATALOGO.md`.
- [x] `docs/04_PLAN_DE_IMPLEMENTACION.md`.
- [x] `docs/05_ARQUITECTURA_IA.md`.
- [x] `AGENTS.md`.
- [x] Agentes en `.opencode/agents/`.

### Base de datos

- [x] Migración `0001_initial_schema.sql`.
- [x] ENUMs, tablas, constraints e índices.
- [x] Funciones y triggers.
- [x] Políticas RLS.
- [x] Políticas de Storage.
- [x] Seed `0002_seed_tropa.sql`.
- [x] Script de usuarios demo.
- [x] Tests pgTAP de RLS.
- [x] Aplicar migraciones al proyecto Supabase `bitacora`.
  - Aplicado mediante la Management API con `scripts/apply_supabase_api.py`.
  - Tropa: 4 etapas, 117 pruebas.
  - Manada: 6 etapas, 100 pruebas.
  - 1 patrulla.
  - RLS verificado con usuarios reales.
  - pgTAP local queda pendiente de un entorno con Docker; la matriz se validó por API.

### Flutter

- [x] Agregar dependencias.
- [x] Crear estructura `app/`, `core/`, `data/`, `features/`.
- [x] Crear `core/constants/enums.dart`.
- [x] Crear modelos:
  - [x] `user_profile_model.dart`.
  - [x] `subgrupo_model.dart`.
  - [x] `etapa_model.dart`.
  - [x] `prueba_model.dart`.
  - [x] `evidencia_model.dart`.
- [x] Crear cliente Supabase y configuración de entorno.
- [x] Bootstrap mínimo de la app.
- [x] Extraer insignias de los PDFs.
- [x] `dart format`.
- [x] `flutter analyze` sin errores.
- [x] `flutter test` pasando.

### Criterio de aceptación

- [x] La app compila.
- [x] `flutter analyze` pasa.
- [x] El esquema SQL está versionado.
- [x] El seed de Tropa es idempotente.
- [x] La documentación refleja el alcance real.
- [x] No hay secretos en el repositorio.
- [ ] Migraciones aplicadas en Supabase (pendiente de credenciales).

## Sprint 2 — Auth, perfiles y navegación

- [x] Pantalla de login con email y contraseña.
- [x] Sesión persistente con Supabase Auth.
- [x] Provider de sesión y perfil.
- [x] Guardas de `go_router` por rol y rama.
- [x] Pantalla “cuenta pendiente” para perfiles inactivos o sin rama.
- [x] Pantalla “en construcción” para adulto/admin.
- [x] Pantalla “rama no disponible” para Manada, Comunidad y Clan.
- [x] Perfil de lectura.
- [x] Edición de nombres, apellidos y avatar.
- [x] Cambio de contraseña.
- [x] Cierre de sesión con confirmación.
- [x] Seed de usuarios demo.
- [x] Tests de UI de login.
- [x] Verificación de repositorios contra Supabase.
  - Login de joven, adulto y admin.
  - Perfil propio y visibilidad por rama.
  - Catálogo de Tropa: 4 etapas y 117 pruebas.
  - Catálogo de Manada: 6 etapas y 100 pruebas.
  - Inserción/eliminación de evidencia por el joven.
  - Adulto ve evidencias de su rama; admin ve todas en solo lectura.
  - Trigger bloquea evidencia para otro joven.
  - Tests automatizados de repositorio quedan pendientes.

### Criterio de aceptación

- [x] Un joven de Tropa entra a `/joven/inicio`.
- [x] Un adulto o admin entra a `/en-construccion`.
- [x] Un joven de otra rama entra a `/rama-no-disponible`.
- [x] El perfil se puede editar sin modificar rol, rama ni subgrupo.
- [ ] Validado con datos reales de Supabase.

## Sprint 3 — Inicio, Mi ruta y evidencias

### Inicio

- [x] Saludo y avatar.
- [x] Tarjeta de etapa actual con insignia.
- [x] Progreso de básicos.
- [x] Botón “Continuar mi ruta”.

### Mi ruta

- [x] `PageView` con 4 slides, incluida Scout de Bolívar.
- [x] Insignia y nombre de etapa.
- [x] Progreso general.
- [x] Grupos con `Total n/t`, `Básicas n/t` y `Opcionales requeridas n/t`.
- [x] Check verde cuando las básicas y las opcionales requeridas están completas.
- [x] Pruebas en gris o verde.
- [x] Cada prueba indica si es básica u opcional.
- [x] Swipe estándar y flechas.
- [x] Indicadores de página.

### Evidencias

- [x] Detalle de requisito.
- [x] Selector cámara/galería.
- [x] Vista previa de foto o video.
- [x] Descripción obligatoria.
- [x] Validación de tamaño y duración.
- [x] Subida a Storage.
- [x] Inserción en `evidencias`.
- [x] Varias fotos y videos por requisito.
- [x] Galería de evidencias.
- [x] Eliminación individual de evidencia.
- [x] Visor de media.
- [x] Swipe vertical en el detalle para ir a la prueba anterior/siguiente.
- [x] Terminología de “prueba” en la interfaz.
- [x] Test unitario de cálculo de progreso.
- [x] Selector de rama Manada/Tropa/Clan en el dashboard.
- [x] Catálogo de Manada cargado en Supabase.
- [x] Conectar el selector con Inicio y Mi ruta para Tropa y Manada.
- [x] Vista de solo lectura cuando la rama seleccionada no es la del perfil.
- [ ] Modelar y cargar Clan.
- [ ] Conectar Clan al selector.
- [ ] Tests automatizados de subida con Storage.

### Criterio de aceptación

- [x] Al subir una evidencia, el requisito pasa a verde (lógica implementada).
- [x] El contador del grupo se actualiza.
- [x] El check verde aparece solo con todos los básicos completos.
- [x] La evidencia se puede reemplazar y eliminar.
- [x] Un joven no puede ver evidencias ajenas.
- [x] Inserción y eliminación verificadas por API con el usuario demo.
- [ ] Validación visual completa en dispositivo desbloqueado.

## Sprint 4 — Adulto, pulido y build

> El panel del adulto en Flutter queda diferido. La versión web está implementada en `backoffice/`; ver [07 — Backoffice](07_BACKOFFICE.md).

- [x] Panel de jóvenes de la unidad (backoffice web).
- [x] Ficha unificada del joven con progreso, logros y evidencias (backoffice web).
- [x] Evidencias en solo lectura para admin, adulto y líder (backoffice web).
- [x] Unidades, pequeños equipos y Staff privada (backoffice web).
- [x] Auto-registro con unidad y equipo (Flutter + Supabase).
- [x] Filtro por unidad y equipo en el listado (backoffice web).
- [x] Tests de RLS con usuarios reales (API).
- [ ] Revisión de accesibilidad.
- [ ] Revisión de textos.
- [ ] Build Android.
- [ ] Build iOS.
- [ ] Documentación de release.

### Criterio de aceptación

- El adulto solo ve jóvenes de su unidad.
- El líder solo ve jóvenes de su equipo.
- El adulto y el líder no pueden editar evidencias.
- El admin ve todas las evidencias en solo lectura y no puede modificarlas.
- Staff solo la ve el admin.
- La app funciona en Android e iOS.

## Fase 2 — Diferida

- [ ] Posts y feed social.
- [ ] Likes y comentarios.
- [ ] Notificaciones push.
- [x] Catálogo de Manada.
- [x] Catálogo de Clan.
- [x] Panel completo de admin (backoffice web).
- [x] Recuperación de contraseña.
- [ ] Google Sign-In.

## Riesgos

| Riesgo | Mitigación |
|---|---|
| RLS mal configurado | Tests pgTAP por rol y rama |
| Evidencias de menores expuestas | Bucket privado y URLs firmadas |
| Catálogo incompleto | Seed idempotente y revisión con dirigente |
| Complejidad de opcionales | Contadores separados; check solo por básicos |
| Falta de assets | Extracción de PDFs y placeholder |
| Cambios de alcance | Documento 00 y 04 como fuente de verdad |

## Definición de terminado por sprint

- Código formateado.
- `flutter analyze` sin errores.
- Tests relevantes pasando.
- Documentación actualizada.
- Sin secretos en Git.
- Resumen de archivos y decisiones.
