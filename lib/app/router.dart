import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/enums.dart';
import '../core/widgets/placeholder_screen.dart';
import '../data/models/user_profile_model.dart';
import '../features/adelanto/presentation/screens/clan_actividad_detalle_screen.dart';
import '../features/adelanto/presentation/screens/clan_evidencia_form_screen.dart';
import '../features/adelanto/presentation/screens/clan_personal_form_screen.dart';
import '../features/adelanto/presentation/screens/inicio_screen.dart';
import '../features/adelanto/presentation/screens/mi_ruta_screen.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import '../features/auth/presentation/screens/account_notice_screen.dart';
import '../features/auth/presentation/screens/change_password_screen.dart';
import '../features/auth/presentation/screens/connection_error_screen.dart';
import '../features/auth/presentation/screens/edit_profile_screen.dart';
import '../features/auth/presentation/screens/forgot_password_screen.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/profile_screen.dart';
import '../features/auth/presentation/screens/register_screen.dart';
import '../features/auth/presentation/screens/reset_password_screen.dart';
import '../features/auth/presentation/screens/verify_email_screen.dart';
import '../features/evidencias/presentation/screens/evidencia_form_screen.dart';
import '../features/evidencias/presentation/screens/evidencia_viewer_screen.dart';
import '../features/evidencias/presentation/screens/prueba_detalle_screen.dart';
import '../features/logros/presentation/screens/mis_logros_screen.dart';
import 'splash_screen.dart';
import 'youth_shell.dart';

class RouterNotifier extends ChangeNotifier {
  RouterNotifier(this.ref) {
    ref.listen<AsyncValue<AuthState>>(
      authStateChangesProvider,
      (_, __) => notifyListeners(),
    );
    ref.listen<AsyncValue<UserProfileModel?>>(
      currentProfileProvider,
      (_, __) => notifyListeners(),
    );
  }

  final Ref ref;

  String? redirect(BuildContext context, GoRouterState state) {
    final location = state.matchedLocation;
    final authAsync = ref.read(authStateChangesProvider);
    final session = ref.read(currentSessionProvider);
    final profileAsync = ref.read(currentProfileProvider);

    final isLogin = location == '/login';
    final isSplash = location == '/splash';
    final isPending = location == '/cuenta-pendiente';
    final isConstruction = location == '/en-construccion';
    final isRamaUnavailable = location == '/rama-no-disponible';
    final isConnectionError = location == '/error-conexion';
    final isRegistro = location == '/registro';
    final isRegistroVerificar = location == '/registro/verificar';
    final isRecuperar = location == '/recuperar';
    final isRecuperarCodigo = location == '/recuperar/codigo';
    final isPublicAuth =
        isLogin ||
        isRegistro ||
        isRegistroVerificar ||
        isRecuperar ||
        isRecuperarCodigo;

    if (authAsync.isLoading) {
      if (session == null) {
        return isPublicAuth ? null : '/login';
      }
      return isSplash ? null : '/splash';
    }

    if (session == null) {
      return isPublicAuth ? null : '/login';
    }

    if (profileAsync.isLoading) {
      return isSplash ? null : '/splash';
    }

    if (profileAsync.hasError) {
      return isConnectionError ? null : '/error-conexion';
    }

    final profile = profileAsync.value;

    if (profile == null || !profile.activo || profile.rama == null) {
      return isPending ? null : '/cuenta-pendiente';
    }

    if (profile.rol == RolUsuario.joven &&
        profile.rama != RamaScout.comunidad) {
      if (isLogin ||
          isSplash ||
          isPending ||
          isConstruction ||
          isRamaUnavailable) {
        return '/joven/inicio';
      }
      return null;
    }

    if (profile.rol == RolUsuario.joven) {
      return isRamaUnavailable ? null : '/rama-no-disponible';
    }

    return isConstruction ? null : '/en-construccion';
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = RouterNotifier(ref);
  ref.onDispose(notifier.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/registro',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/registro/verificar',
        builder:
            (context, state) => VerifyEmailScreen(
              email: state.uri.queryParameters['email'] ?? '',
            ),
      ),
      GoRoute(
        path: '/recuperar',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/recuperar/codigo',
        builder:
            (context, state) => ResetPasswordScreen(
              email: state.uri.queryParameters['email'] ?? '',
            ),
      ),
      GoRoute(
        path: '/cuenta-pendiente',
        builder:
            (context, state) => const AccountNoticeScreen(
              title: 'Cuenta pendiente',
              message:
                  'Tu cuenta todavía no está activa o no tiene una rama asignada. '
                  'Pide a un administrador que complete tu perfil.',
              icon: Icons.hourglass_empty,
            ),
      ),
      GoRoute(
        path: '/en-construccion',
        builder:
            (context, state) => const AccountNoticeScreen(
              title: 'En construcción',
              message:
                  'Este módulo estará disponible en una próxima iteración. '
                  'Por ahora Bitácora cubre la ruta de jóvenes de Manada, Tropa y Clan.',
              icon: Icons.construction_outlined,
            ),
      ),
      GoRoute(
        path: '/rama-no-disponible',
        builder:
            (context, state) => const AccountNoticeScreen(
              title: 'Rama no disponible',
              message:
                  'Comunidad todavía no tiene catálogo de Adelanto Progresivo. '
                  'Manada, Tropa y Clan ya están disponibles.',
              icon: Icons.info_outline,
            ),
      ),
      GoRoute(
        path: '/error-conexion',
        builder: (context, state) => const ConnectionErrorScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return YouthShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/joven/inicio',
                builder: (context, state) => const InicioScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/joven/ruta',
                builder: (context, state) => const MiRutaScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/joven/logros',
                builder: (context, state) => const MisLogrosScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/joven/perfil',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/joven/perfil/editar',
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/joven/perfil/password',
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: '/joven/clan/:etapaId/personal/nueva',
        builder:
            (context, state) => ClanPersonalFormScreen(
              etapaId: state.pathParameters['etapaId']!,
            ),
      ),
      GoRoute(
        path: '/joven/clan/:etapaId/personal/:personalId/evidencia',
        builder:
            (context, state) => ClanEvidenciaFormScreen(
              etapaId: state.pathParameters['etapaId']!,
              personalId: state.pathParameters['personalId']!,
            ),
      ),
      GoRoute(
        path: '/joven/clan/:etapaId/personal/:personalId',
        builder:
            (context, state) => ClanActividadDetalleScreen(
              etapaId: state.pathParameters['etapaId']!,
              personalId: state.pathParameters['personalId']!,
            ),
      ),
      GoRoute(
        path: '/joven/clan/:etapaId/actividad/:actividadId/evidencia',
        builder:
            (context, state) => ClanEvidenciaFormScreen(
              etapaId: state.pathParameters['etapaId']!,
              actividadId: state.pathParameters['actividadId']!,
            ),
      ),
      GoRoute(
        path: '/joven/clan/:etapaId/actividad/:actividadId',
        builder:
            (context, state) => ClanActividadDetalleScreen(
              etapaId: state.pathParameters['etapaId']!,
              actividadId: state.pathParameters['actividadId']!,
            ),
      ),
      GoRoute(
        path: '/joven/prueba/:pruebaId/evidencia',
        builder:
            (context, state) => EvidenciaFormScreen(
              pruebaId: state.pathParameters['pruebaId']!,
            ),
      ),
      GoRoute(
        path: '/joven/prueba/:pruebaId',
        builder:
            (context, state) => PruebaDetalleScreen(
              pruebaId: state.pathParameters['pruebaId']!,
            ),
      ),
      GoRoute(
        path: '/joven/evidencia/:evidenciaId',
        builder:
            (context, state) => EvidenciaViewerScreen(
              evidenciaId: state.pathParameters['evidenciaId']!,
            ),
      ),
    ],
    errorBuilder:
        (context, state) => PlaceholderScreen(
          title: 'Página no encontrada',
          message: state.error?.toString() ?? 'La ruta no existe.',
          icon: Icons.error_outline,
        ),
  );
});
