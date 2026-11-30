# 04 — Plan de implementación

## Estado general

- **Sprint actual:** Sprint 1 — Setup, documentación, SQL/RLS y modelos.
- **Rama activa:** Tropa.
- **Rol activo:** joven.
- **Feed social:** diferido.
- **Panel adulto/admin:** diferido.

## Sprint 1 — Setup, documentación, SQL/RLS y modelos

### Repositorio

- [ ] Inicializar Git con rama `main`.
- [ ] Agregar `.gitignore` para `.env`, `supabase/.temp/` y `/binarios/`.
- [ ] Crear licencia MIT.
- [ ] Crear repositorio público `acostheta/bitacora`.
- [ ] Configurar `origin` y hacer el primer push.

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
- [ ] Script de usuarios demo.
- [ ] Tests pgTAP de RLS.
- [ ] Aplicar migraciones al proyecto Supabase `bitacora`.

### Flutter

- [ ] Agregar dependencias.
- [ ] Crear estructura `app/`, `core/`, `data/`, `features/`.
- [ ] Crear `core/constants/enums.dart`.
- [ ] Crear modelos:
  - [ ] `user_profile_model.dart`.
  - [ ] `subgrupo_model.dart`.
  - [ ] `etapa_model.dart`.
  - [ ] `prueba_model.dart`.
  - [ ] `evidencia_model.dart`.
- [ ] Crear cliente Supabase y configuración de entorno.
- [ ] Bootstrap mínimo de la app.
- [ ] Extraer insignias de los PDFs.
- [ ] `dart format`.
- [ ] `flutter analyze` sin errores.

### Criterio de aceptación

- La app compila.
- `flutter analyze` pasa.
- El esquema SQL está versionado.
- El seed de Tropa es idempotente.
- La documentación refleja el alcance real.
- No hay secretos en el repositorio.

## Sprint 2 — Auth, perfiles y navegación

- [ ] Pantalla de login con email y contraseña.
- [ ] Sesión persistente con Supabase Auth.
- [ ] Provider de sesión y perfil.
- [ ] Guardas de `go_router` por rol y rama.
- [ ] Pantalla “cuenta pendiente” para perfiles inactivos o sin rama.
- [ ] Pantalla “en construcción” para adulto/admin.
- [ ] Pantalla “rama no disponible” para Manada, Comunidad y Clan.
- [ ] Perfil de lectura.
- [ ] Edición de nombres, apellidos y avatar.
- [ ] Cambio de contraseña.
- [ ] Cierre de sesión con confirmación.
- [ ] Seed de usuarios demo.
- [ ] Tests de auth y perfil.

### Criterio de aceptación

- Un joven de Tropa entra a `/joven/inicio`.
- Un adulto o admin entra a `/en-construccion`.
- Un joven de otra rama entra a `/rama-no-disponible`.
- El perfil se puede editar sin modificar rol, rama ni subgrupo.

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
