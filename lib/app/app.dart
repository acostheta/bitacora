import 'package:flutter/material.dart';

import '../core/config/env.dart';
import '../core/widgets/config_error_screen.dart';
import 'router.dart';
import 'theme.dart';

class BitacoraApp extends StatelessWidget {
  const BitacoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Env.isConfigured) {
      return const ConfigErrorScreen();
    }

    return MaterialApp.router(
      title: 'Bitácora',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: appRouter,
    );
  }
}
