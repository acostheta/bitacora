# 03 — Reglas de negocio y catálogo

## 1. Principios

1. El joven es el protagonista de su Adelanto Progresivo.
2. Subir una evidencia equivale a declarar la prueba como cumplida.
3. El adulto acompaña y consulta; no aprueba ni rechaza.
4. El admin administra el sistema; lee evidencias de todas las unidades, sin editarlas.
5. La seguridad se aplica en PostgreSQL, no solo en la interfaz.
6. El catálogo de Adelanto existe para Manada, Tropa, Comunidad y Clan.
7. Adultos y jóvenes pertenecen a una unidad; los jóvenes también a un pequeño equipo.
8. Staff es una unidad privada para perfiles sin rama; solo la ve el admin.

## 2. Roles

| Rol | Descripción |
|---|---|
| `admin` | Administra catálogo, unidades, equipos y usuarios. Lee evidencias de todas las unidades, sin editarlas. |
| `adulto` | Pertenece a una unidad. Gestiona jóvenes y equipos de su unidad y lee evidencias. |
| `joven` | Consulta su ruta, sube evidencias y edita su perfil. |
| `joven líder` | Guía (Tropa) o coordinador (Comunidad). Lee la ficha y evidencias de su pequeño equipo. |

> El antiguo rol `scouter` fue renombrado a `adulto`.

## 3. Matriz de permisos

| Acción | Admin | Adulto | Joven líder | Joven |
|---|---|---|---|---|
| Ver catálogo | Sí | Sí | Sí | Sí |
| Crear/editar catálogo | Sí | No | No | No |
| Crear/editar unidades | Sí | No | No | No |
| Gestionar equipos | Sí | Su unidad | No | No |
| Ver perfiles | Todos | Jóvenes de su unidad | Jóvenes de su equipo | Solo el propio |
| Crear usuarios | Sí | No | No | No |
| Editar jóvenes | Sí | Equipo/estado de su unidad | No | No |
| Marcar líder | Sí | No | No | No |
| Subir evidencia | No | No | No | Sí, propias |
| Ver evidencia | Todas, solo lectura | Su unidad, solo lectura | Su equipo, solo lectura | Propias |
| Editar/eliminar evidencia | No | No | No | Propias |
| Aprobar/rechazar evidencia | No existe | No existe | No existe | No existe |

## 4. Ramas

| Rama | Catálogo | Pequeño equipo de jóvenes |
|---|---|---|
| `manada` | Sí (pruebas e indicadores) | Obligatorio |
| `tropa` | Sí (pruebas e indicadores) | Obligatorio |
| `comunidad` | Sí (indicadores de logro) | Obligatorio |
| `clan` | Sí (actividades e indicadores) | Obligatorio |

### Regla de Comunidad

- Tiene 4 etapas:
  - Peregrino.
  - Precursor.
  - Viajero.
  - Caminante Visionario (máxima insignia).
- No tiene pruebas de Adelanto.
- No se cargan evidencias de pruebas para Comunidad.
- Su avance se gestiona con **Mis logros**.
- El CHECK `etapas_solo_catalogo_check` permite `manada`, `tropa`, `comunidad` y `clan`.

## 5. Unidades y pequeños equipos

### Unidad

- Tiene nombre y tipo (`manada`, `tropa`, `comunidad`, `clan`).
- Puede haber varias unidades del mismo tipo.
- El tipo no se cambia después de crear la unidad.
- Admin, adulto y joven pertenecen a una unidad.
- Staff es privada: solo la ve el admin.

### Pequeño equipo

- Pertenece a una unidad.
- Todos los jóvenes tienen uno.
- Manada, Tropa, Comunidad y Clan pueden tener equipos.
- El nombre es único dentro de la unidad.
- Cada unidad tiene un equipo “Sin asignar” protegido.
- Al eliminar un equipo, sus jóvenes pasan a “Sin asignar”.
- Los adultos no tienen equipo.

### Restricciones generales

- Admin: Staff, sin equipo.
- Adulto: unidad, sin equipo.
- Joven: unidad y equipo obligatorios.
- Líder: solo joven de Tropa o Comunidad.
- El trigger `validar_subgrupo_profile` verifica unidad, equipo, rama y liderazgo.

## 6. Flujo de evidencia

```text
Joven elige requisito
        │
        ▼
Selecciona foto o video
        │
        ▼
Escribe descripción obligatoria
        │
        ▼
Sube archivo a Storage
        │
        ▼
Inserta fila en evidencias
        │
        ▼
Prueba queda cumplida
        │
        ├── Joven ve su evidencia
        ├── Adulto de su unidad la ve en solo lectura
        ├── Líder de su equipo la ve en solo lectura
        └── Admin la ve desde cualquier unidad
```

Reglas:

- Un requisito puede tener **varias evidencias**: varias fotos y videos.
- Cada archivo es una fila independiente en `evidencias`.
- La prueba está cumplida si existe al menos una evidencia.
- El joven puede agregar más archivos sin reemplazar los anteriores.
- Puede eliminar una evidencia individual o todas.
- No hay estado `pendiente`, `aprobada` o `rechazada`.
- No hay comentario de revisión.
- El adulto, el líder y el admin no pueden modificar la evidencia.

## 7. Progreso

### Por requisito

- Cumplido si existe una fila en `evidencias` para ese joven y esa prueba.
- Pendiente si no existe.

### Por grupo

Cada grupo muestra:

```text
Total n/t        Básicas n/t        Opcionales n/requeridas
```

- Cada prueba indica si es **Básica** u **Opcional**.
- `grupo_minimo` define cuántas opcionales se requieren en el grupo.
- `0` significa que el grupo solo exige las básicas.
- En Scout de Bolívar, los grupos electivos exigen **2 opcionales**.
- El total del grupo es `básicas + opcionales requeridas`.
- El check verde aparece cuando están completas las básicas y las opcionales requeridas.
- Las opcionales adicionales se muestran como disponibles, pero no aumentan el total requerido.

### Por etapa

- Progreso general = pruebas requeridas cumplidas / pruebas requeridas totales.
- La etapa se considera completa cuando todos sus grupos están completos.
- Las pruebas opcionales que exceden el mínimo no inflan el progreso.

## 8. Catálogo de Tropa

El catálogo completo, texto por texto, está en [Adelanto Básico — Tropa](adelanto-basico-tropa.md).

### Resumen

| Etapa | Grupos | Básicas | Opcionales disponibles | Total disponible |
|---|---:|---:|---:|---:|
| Aventurero | 1 | 9 | 0 | 9 |
| Explorador | 8 | 33 | 16 | 49 |
| Pionero | 8 | 24 | 14 | 38 |
| Scout de Bolívar | 4 | 4 | 17 | 21 |
| **Total** | **21** | **70** | **47** | **117** |

### Aventurero

Un solo grupo: **Pruebas de la etapa**.

9 pruebas básicas:

1. Ley, Principios y Promesa.
2. Uniforme Scout.
3. Firma y Tótem de Patrulla.
4. Señales y rastro.
5. Morral y excursión.
6. Flor de Lis.
7. Saludos y señales.
8. Historia del Escultismo.
9. Solicitud de Promesa.

### Explorador

| Grupo | Básicos | Opcionales | Total |
|---|---:|---:|---:|
| Nudos y Amarres | 2 | 3 | 5 |
| Fuego y Cocina | 6 | 2 | 8 |
| Equipo y Herramienta | 3 | 2 | 5 |
| Orientación y Exploración | 7 | 3 | 10 |
| Primeros Auxilios | 5 | 1 | 6 |
| Comunicaciones | 3 | 3 | 6 |
| Seguridad | 4 | 1 | 5 |
| Espiritualidad | 3 | 1 | 4 |
| **Total** | **33** | **16** | **49** |

### Pionero

| Grupo | Básicos | Opcionales | Total |
|---|---:|---:|---:|
| Nudos y Amarres | 1 | 1 | 2 |
| Fuego y Cocina | 3 | 4 | 7 |
| Equipo y Herramienta | 2 | 1 | 3 |
| Comunicaciones | 3 | 1 | 4 |
| Seguridad | 3 | 3 | 6 |
| Espiritualidad | 3 | 1 | 4 |
| Orientación y Exploración | 3 | 2 | 5 |
| Primeros Auxilios | 6 | 1 | 7 |
| **Total** | **24** | **14** | **38** |

### Scout de Bolívar

Cuarta slide, marcada como **máxima insignia**.

| Grupo | Básicas | Opcionales | Mínimo requerido |
|---|---:|---:|---:|
| Proyecto de Vida | 4 | 0 | 4 básicas |
| Desarrollo Personal | 0 | 6 | elegir 2 |
| Desafío Scout | 0 | 5 | elegir 2 |
| Acción Social | 0 | 6 | elegir 2 |
| **Total** | **4** | **17** | **10 requeridas** |

Además exige, fuera de Bitácora:

- 2 especialidades en nivel Oro.
- 1 Línea Institucional de Servicio (LIS).
- Actividades preprogramadas y cursos REME.

## 9. Catálogo de Manada

Cargado en Supabase y visible en Inicio/Mi ruta al elegir Manada.

| Etapa | Grupos | Pruebas |
|---|---:|---:|
| Lobato o Lobezna | 11 | 13 |
| Huella Fresca | 12 | 24 |
| Huella Alerta | 12 | 25 |
| Huella Ágil | 10 | 21 |
| Huella Libre | 7 | 11 |
| Lobo Saltarín (máxima insignia + desvinculación) | 3 | 6 |
| **Total** | **55** | **100** |

> En esta carga inicial todas las pruebas de Manada quedaron como `basico` con `grupo_minimo = 0`. El 20 % opcional que menciona el documento debe validarse con un dirigente antes de marcarlo.

## 9.1 Catálogo de Clan

El Clan usa un **catálogo compartido** de actividades: las mismas actividades aplican a todas las etapas, y cada etapa define cuántas debe cumplir.

- 3 áreas: Servicio Social y Comunidad, Vivencia al Aire Libre y Desarrollo Personal.
- 17 subáreas.
- 204 actividades (102 básicas y 102 opcionales).
- Tabla `clan_actividades`.
- Cuotas en `etapas.basicos_requeridos`, `etapas.opcionales_requeridos` y `etapas.personales_requeridos`.

| Etapa | Básicas | Opcionales | Personales |
|---|---:|---:|---:|
| Precursor(a) | 2 | 2 | — |
| Expedicionario(a) | 12 | 9 | — |
| Descubridor(a) | 9 | 6 | — |
| Fundador(a) | 6 | 9 | 3 |
| Rover Ciudadano (máxima insignia) | — | 9 | 3 |

- La etapa actual es la primera que no alcanza sus cuotas.
- Una actividad cuenta una sola vez por etapa, aunque tenga varias fotos o videos.
- La misma actividad puede registrarse en etapas distintas si el joven la vuelve a cumplir.
- Las actividades personales se crean por etapa y solo cuentan cuando tienen evidencia.

> Ver `docs/06_HANDOFF.md` para el estado de la implementación.

> La carga de evidencias de Clan está habilitada: cada evidencia se vincula a una etapa y a una actividad compartida o a una actividad personal. El progreso se calcula por etapa y cuenta básicas, opcionales y personales requeridas.

## 10. Máxima insignia

**Scout de Bolívar** se muestra como la **cuarta slide** de Mi ruta y está marcada como máxima insignia. Sus grupos electivos usan `grupo_minimo = 2`: el total cuenta solo 2 opcionales requeridas, aunque haya 5 o 6 disponibles.

## 10.1 Mis logros (indicadores de logro)

**Mis logros** está dedicado exclusivamente a los indicadores de logro.
**Mi ruta** está dedicada al Adelanto Básico: pruebas en Manada/Tropa y actividades en Clan. Comunidad no tiene Adelanto Básico.

Los indicadores salen de `binarios/Indicadores-de-Logro-ASV.pdf` y están transcritos en `indicadores.md`. Para la app se agrupan por unidad según las etapas del documento:

- Manada: etapas 1 y 2 → 183 indicadores.
- Tropa: etapas 3 y 4 → 196 indicadores.
- Comunidad: etapa 5 → 103 indicadores.
- Clan: etapa 6 → 39 indicadores.

### Catálogo y metas

- El catálogo es único por unidad y está organizado por área de desarrollo.
- Ningún indicador pertenece a una etapa.
- Cada etapa de la app tiene una meta total de indicadores en `etapas.indicadores_requeridos`.
- La suma de metas de todas las etapas es igual al total del catálogo de la unidad.
- Metas iniciales:
  - Manada: 31, 30, 31, 30, 31, 30.
  - Tropa: 49, 49, 49, 49.
  - Comunidad: 26, 26, 26, 25.
  - Clan: 8, 7, 8, 8, 8.
- El joven elige del catálogo completo los indicadores que va a cumplir para cada etapa.
- Puede reservar indicadores de etapas futuras con fecha meta. Las etapas futuras no se marcan como cumplidas hasta que sean la etapa actual.
- La etapa actual se completa cuando sus indicadores cumplidos alcanzan la meta.
- Un indicador cumplido queda consumido y no se reutiliza en otra etapa.
- Todos los indicadores del catálogo deben cumplirse.
- Se pueden desmarcar y editar indicadores con mensaje de confirmación.
- Si una etapa ya completada baja de su meta, se reabre y las etapas posteriores quedan bloqueadas hasta completarla de nuevo.
- En la vista de otra rama, los indicadores se muestran en solo lectura.
- En Comunidad, **Mis logros** usa una vista de constelación: la etapa seleccionada al centro, con su barra de progreso y `cumplidos/meta`, y las seis áreas de desarrollo como burbujas. Cada burbuja muestra los indicadores cumplidos y reservados de esa área durante la etapa, sin total del área, y abre una vista completa del área con su mosaico. Arriba se muestra el avance hacia la máxima insignia. La meta de cada etapa se presenta como un reto: el joven elige libremente los indicadores y las áreas no tienen cuota. Se cambia de etapa con las flechas o deslizando.

| Unidad | Indicadores | Etapas de la app |
|---|---:|---:|
| Manada | 183 | 6 |
| Tropa | 196 | 4 |
| Comunidad | 103 | 4 |
| Clan | 39 | 5 |

Tablas:

- `indicadores_logro`: catálogo de indicadores por rama, área y orden. No tiene `etapa_id`.
- `logros_joven`: indicador asignado por el joven a una etapa, con `etapa_id`, `fecha_meta`, `fecha_real` y `nota`. Único por joven e indicador.
- `etapas.indicadores_requeridos`: meta total de indicadores de la etapa.
- `clan_metas_joven`: metas de Clan por joven, etapa y actividad/personal, con `fecha_meta`, `fecha_real` y `nota`.
- `evidencia_participantes`: jóvenes etiquetados en una evidencia compartida.
- En Clan, la fecha real puede tomarse de la fecha de la primera evidencia.

### Evidencias compartidas

- Al subir una evidencia, el joven puede etiquetar uno o varios miembros de su grupo.
- Manada y Comunidad: miembros de su unidad.
- Tropa: miembros de su patrulla.
- Clan: miembros de su equipo y/o de su unidad.
- Las actividades personales de Clan no se comparten; solo cuentan para su dueño.
- La evidencia cuenta como cumplida para el dueño y para todos los etiquetados.
- El dueño puede quitar etiquetas y eliminar la evidencia; los etiquetados solo pueden verla.

## 11. Autenticación y acceso

- Email y contraseña.
- Registro público habilitado sin confirmación de correo.
- El joven elige su rama al registrarse: Manada, Tropa, Comunidad o Clan.
- La cuenta se activa automáticamente y entra directo a la app.
- Recuperación de contraseña por código de 6 dígitos.
- Cambio de contraseña desde el perfil.
- Los códigos de recuperación usan un SMTP propio; el correo por defecto de Supabase Free no permite editar plantillas.
- Usuarios demo creados por script.
- Adulto y admin ven “en construcción” en esta iteración.

## 12. Validaciones de negocio

| Regla | Dónde se aplica |
|---|---|
| Patrulla solo en Tropa | CHECK en `subgrupos` + trigger de perfil |
| Equipo solo en Comunidad | CHECK en `subgrupos` + trigger de perfil |
| Subgrupo nulo para admin/adulto/manada/clan | CHECK + trigger |
| Comunidad sin pruebas de Adelanto | CHECK en `etapas` + RLS de `pruebas` |
| Joven solo evidencia su propia prueba | RLS + trigger |
| Prueba debe ser de la rama del joven | Trigger `validar_evidencia` |
| Una prueba puede tener varias evidencias | Índice no único `(joven_id, prueba_id)` |
| Admin lee todas las evidencias | RLS de solo lectura; sin permiso de escritura |
| Adulto no edita evidencias | RLS solo de lectura |
| Campos sensibles de perfil protegidos | Trigger `proteger_campos_profile` |
