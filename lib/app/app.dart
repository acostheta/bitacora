import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/env.dart';
import '../core/constants/enums.dart';
import '../core/widgets/config_error_screen.dart';
import '../features/adelanto/presentation/providers/rama_seleccionada_provider.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import 'router.dart';
import 'theme.dart';

class BitacoraApp extends ConsumerWidget {
  const BitacoraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!Env.isConfigured) {
      return const ConfigErrorScreen();
    }

    final profile = ref.watch(currentProfileProvider).value;
    final ramaSeleccionada = ref.watch(ramaSeleccionadaProvider);

    ref.listen(currentProfileProvider, (previous, next) {
      final perfil = next.value;
      final ramaPerfil = perfil?.rama;
      if (perfil?.rol == RolUsuario.joven && ramaPerfil != null) {
        ref.read(ramaSeleccionadaProvider.notifier).seleccionar(ramaPerfil);
      }
    });

    final theme =
        profile == null
            ? AppTheme.forRama(RamaScout.manada)
            : (profile.rol == RolUsuario.adulto ||
                profile.rol == RolUsuario.admin)
            ? AppTheme.forAdult()
            : AppTheme.forRama(ramaSeleccionada);

    return MaterialApp.router(
      title: 'Bitácora',
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: const Locale('es'),
      supportedLocales: const [Locale('es'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
