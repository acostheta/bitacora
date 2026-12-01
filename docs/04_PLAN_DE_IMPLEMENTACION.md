# 04 — Plan de implementación

## Estado general

- **Sprint actual:** Sprint 1 — Setup, documentación, SQL/RLS y modelos.
- **Rama activa:** Tropa.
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
  - 3 etapas, 96 pruebas (66 básicas + 30 opcionales), 1 patrulla.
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
  - Catálogo de 3 etapas y 96 pruebas.
  - Inserción/eliminación de evidencia por el joven.
  - Adulto ve evidencias de su rama; admin no ve evidencias.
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

- [ ] Saludo y avatar.
- [ ] Tarjeta de etapa actual con insignia.
- [ ] Progreso de básicos.
- [ ] Botón “Continuar mi ruta”.

### Mi ruta

- [ ] `PageView` con 3 slides.
- [ ] Insignia y nombre de etapa.
- [ ] Progreso general.
- [ ] Grupos con `Básicos n/t` y `Opcionales n/t`.
- [ ] Check verde cuando los básicos están completos.
- [ ] Requisitos en gris o verde.
- [ ] Swipe estándar y flechas.
- [ ] Indicadores de página.

### Evidencias

- [ ] Detalle de requisito.
- [ ] Selector cámara/galería.
- [ ] Vista previa de foto o video.
- [ ] Descripción obligatoria.
- [ ] Validación de tamaño y duración.
- [ ] Subida a Storage.
- [ ] Inserción en `evidencias`.
- [ ] Reemplazo de evidencia.
- [ ] Eliminación de evidencia.
- [ ] Visor de media.
- [ ] Tests de subida y progreso.

### Criterio de aceptación

- Al subir una evidencia, el requisito pasa a verde.
- El contador del grupo se actualiza.
- El check verde aparece solo con todos los básicos completos.
- La evidencia se puede reemplazar y eliminar.
- Un joven no puede ver evidencias ajenas.

## Sprint 4 — Adulto, pulido y build

> El panel completo del adulto puede moverse a una iteración posterior. En el MVP actual, el adulto ve “en construcción”.

- [ ] Panel de jóvenes de la rama.
- [ ] Progreso por joven.
- [ ] Evidencias en solo lectura.
- [ ] Filtros por patrulla.
- [ ] Tests de RLS para adulto.
- [ ] Revisión de accesibilidad.
- [ ] Revisión de textos.
- [ ] Build Android.
- [ ] Build iOS.
- [ ] Documentación de release.

### Criterio de aceptación

- El adulto solo ve jóvenes de su rama.
- El adulto no puede editar evidencias.
- El admin no ve evidencias.
- La app funciona en Android e iOS.

## Fase 2 — Diferida

- [ ] Posts y feed social.
- [ ] Likes y comentarios.
- [ ] Notificaciones push.
- [ ] Catálogo de Manada.
- [ ] Catálogo de Clan.
- [ ] Panel completo de admin.
- [ ] Recuperación de contraseña.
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
