# 01 — Arquitectura y stack

## 1. Objetivo

Bitácora es una app Flutter para que los jóvenes de la rama Tropa consulten su Adelanto Progresivo, suban evidencias de sus pruebas y vean su avance. El adulto de la rama puede consultar el progreso y las evidencias en modo lectura.

La arquitectura está pensada para:

- Mantener las reglas de negocio en PostgreSQL, no solo en la UI.
- Permitir que el catálogo crezca a Manada, Comunidad y Clan sin reescribir la app.
- Separar el código por funcionalidad.
- Facilitar el trabajo de agentes de IA con límites claros por carpeta.

## 2. Stack

| Capa | Tecnología | Uso |
|---|---|---|
| Frontend | Flutter | Android e iOS |
| Estado | `flutter_riverpod` | Providers, `AsyncNotifier`, estados de carga/error |
| Navegación | `go_router` | Rutas declarativas, deep links y guards por rol |
| Backend | Supabase | Auth, PostgreSQL, Storage y RLS |
| Base de datos | PostgreSQL 17 | Catálogo, perfiles, evidencias y seguridad |
| Multimedia | `image_picker` | Cámara y galería |
| Video | `video_player` + `chewie` | Reproducción de evidencias |
| Imágenes | `cached_network_image` | Avatares y miniaturas |
| Fechas | `intl` | Formato local en español |

### Por qué Supabase

- PostgreSQL real, con constraints, triggers y RLS.
- Auth incluido y sin servidor propio.
- Storage con políticas por bucket y carpeta.
- Cliente oficial para Flutter.
- Migraciones versionadas con Supabase CLI.

### Por qué Riverpod

- Providers testeables y desacoplados del widget tree.
- `AsyncValue` para loading/error/data sin lógica repetida.
- Facilita separar repositorios, casos de uso y presentación.

### Por qué go_router

- Rutas declarativas y centralizadas.
- `redirect` para autenticación y rol.
- `StatefulShellRoute` para el bottom navigation.
- Deep links para el callback de Auth.

## 3. Tema por unidad

El `MaterialApp` cambia el `ColorScheme` según la rama seleccionada o el rol:

| Unidad | Color |
|---|---|
| Manada | Amarillo |
| Tropa | Verde |
| Comunidad | Azul |
| Clan | Rojo |
| Adultos | Vinotinto |

- El tema por defecto (login) usa el amarillo de Manada.
- El tema se aplica según la rama del perfil del joven o el rol adulto/admin.
- La app no permite que un joven cambie de rama desde la interfaz.
- Los estados “completado” conservan el verde semántico.
- Los íconos de Manada se extrajeron de `binarios/adelanto-progresivo-manada.pdf` y viven en `assets/insignias/manada/`.

## 4. Arquitectura Feature-First

```text
lib/
├── app/
│   ├── app.dart
│   ├── router.dart
│   └── theme.dart
├── core/
│   ├── config/
│   │   └── env.dart
│   ├── constants/
│   │   └── enums.dart
│   ├── errors/
│   │   └── app_exception.dart
│   ├── supabase/
│   │   └── supabase_client.dart
│   ├── utils/
│   └── widgets/
│       ├── app_button.dart
│       ├── app_empty_state.dart
│       ├── app_error_state.dart
│       └── app_loading.dart
├── data/
│   └── models/
│       ├── user_profile_model.dart
│       ├── subgrupo_model.dart
│       ├── etapa_model.dart
│       ├── prueba_model.dart
│       └── evidencia_model.dart
└── features/
    ├── auth/
    │   ├── data/
    │   │   └── auth_repository.dart
    │   ├── domain/
    │   └── presentation/
    │       ├── providers/
    │       └── screens/
    ├── usuarios_admin/
    │   ├── data/
    │   ├── domain/
    │   └── presentation/
    ├── adelanto/
    │   ├── data/
    │   ├── domain/
    │   └── presentation/
    └── evidencias/
        ├── data/
        ├── domain/
        └── presentation/
```

### Reglas de dependencia

- `features/*` puede importar `core/*` y `data/models/*`.
- `features/*` no debe importar la capa `presentation` de otra feature.
- La comunicación entre features se hace por repositorios, providers o rutas.
- `core/*` no debe importar `features/*`.
- `data/models/*` no debe importar Flutter ni Supabase.

### Capas internas de una feature

| Carpeta | Responsabilidad |
|---|---|
| `data/` | Repositorios y acceso a Supabase |
| `domain/` | Entidades, reglas y casos de uso simples |
| `presentation/` | Pantallas, widgets y providers |

Para el MVP no se implementa una arquitectura hexagonal completa. Se usa un **repository pattern pragmático**: una clase por feature que encapsula las consultas y devuelve modelos.

## 4. Rutas

```text
/splash
/login

/joven/inicio
/joven/ruta
/joven/perfil
/joven/perfil/editar
/joven/perfil/password

/joven/requisito/:pruebaId
/joven/evidencia/:evidenciaId

/en-construccion
/rama-no-disponible
```

### Guards

- Sin sesión → `/login`.
- Sesión con rol `joven` y rama `tropa` → `/joven/inicio`.
- Sesión con rol `joven` y otra rama → `/rama-no-disponible`.
- Sesión con rol `adulto` o `admin` → `/en-construccion`.
- Perfil inactivo o sin rama → `/en-construccion` o pantalla de cuenta pendiente.

`go_router` se configura con `refreshListenable` sobre el estado de autenticación.

## 5. Navegación principal

`StatefulShellRoute.indexedStack` con tres branches:

1. Inicio
2. Mi ruta
3. Mi perfil

“Mi ruta” es un `PageView` de tres páginas. El estado de la página se conserva al cambiar de tab.

## 6. Manejo de estado

- Un provider por repositorio.
- `FutureProvider` para lecturas.
- `AsyncNotifier` para operaciones con escritura.
- `AsyncValue.when` para loading/error/data.
- Los providers de sesión y perfil viven en `features/auth`.
- Los providers de catálogo y progreso viven en `features/adelanto`.
- Los providers de evidencia viven en `features/evidencias`.

## 7. Manejo de errores

`AppException` normaliza:

- Errores de Supabase Auth.
- Errores de PostgREST.
- Errores de Storage.
- Errores de validación local.

La UI muestra mensajes en español y nunca expone detalles técnicos ni tokens.

## 8. Configuración de entorno

La app usa `String.fromEnvironment`:

```dart
class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
```

Ejecución local:

```powershell
flutter run `
  --dart-define=SUPABASE_URL=https://<ref>.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=<anon-key>
```

Nunca se versiona `.env`. El archivo `.env.example` documenta las variables.

## 9. Convenciones de código

- Carpetas y archivos en inglés; términos de dominio en español.
- Modelos con `fromJson`, `toJson` y `copyWith`.
- Enums con `fromDb`, `toDb` y `label`.
- Widgets privados con prefijo `_`.
- Sin lógica de negocio en widgets.
- Sin `service_role` en Flutter.
- Fechas en UTC en la base; formato local en la UI.
- Textos de interfaz en español.
- `dart format` y `flutter analyze` obligatorios antes de cada entrega.

## 10. Assets

```text
assets/
└── insignias/
    └── tropa/
        ├── aventurero.jpeg
        ├── explorador.jpeg
        └── pionero.jpeg
```

Las imágenes se extraen de los PDFs de la ASV. Si falta una, se usa un placeholder definido en `core/widgets`.

## 11. Testing

- **Unit tests:** enums, modelos, validadores y cálculos de progreso.
- **Widget tests:** Inicio, Mi ruta, Detalle de requisito y Perfil.
- **Repository tests:** con cliente Supabase mockeado.
- **SQL tests:** pgTAP para RLS y triggers.
- **Golden tests:** opcionales para insignias y tarjetas de etapa.

## 12. CI propuesto

```text
flutter analyze
flutter test
dart format --set-exit-if-changed .
supabase db lint
```

Se puede agregar GitHub Actions cuando el repo esté estable.

## 13. Decisiones de alcance

- Solo Tropa en la primera iteración.
- Sin feed social.
- Sin aprobación de evidencias.
- Sin registro público.
- Adulto y admin con pantalla “en construcción”.
- El catálogo completo de Manada y Clan se agrega después.
