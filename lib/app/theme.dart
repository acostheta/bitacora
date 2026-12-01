import 'package:flutter/material.dart';

import '../core/constants/enums.dart';

class AppColors {
  const AppColors._();

  static const Color manada = Color(0xFFF9A825);
  static const Color manadaClaro = Color(0xFFFFF8E1);

  static const Color tropa = Color(0xFF1B5E20);
  static const Color tropaClaro = Color(0xFFE8F5E9);

  static const Color comunidad = Color(0xFF0D47A1);
  static const Color comunidadClaro = Color(0xFFE3F2FD);

  static const Color clan = Color(0xFFB71C1C);
  static const Color clanClaro = Color(0xFFFFEBEE);

  static const Color adulto = Color(0xFF6A1B2E);
  static const Color adultoClaro = Color(0xFFF3E5EC);

  // Aliases semánticos usados para estados completados.
  static const Color verde = tropa;
  static const Color verdeClaro = tropaClaro;

  static const Color arena = Color(0xFFF5E9D7);
  static const Color gris = Color(0xFF9E9E9E);
  static const Color grisClaro = Color(0xFFF2F2F2);

  static Color colorForRama(RamaScout rama) {
    switch (rama) {
      case RamaScout.manada:
        return manada;
      case RamaScout.tropa:
        return tropa;
      case RamaScout.comunidad:
        return comunidad;
      case RamaScout.clan:
        return clan;
    }
  }

  static Color softForRama(RamaScout rama) {
    switch (rama) {
      case RamaScout.manada:
        return manadaClaro;
      case RamaScout.tropa:
        return tropaClaro;
      case RamaScout.comunidad:
        return comunidadClaro;
      case RamaScout.clan:
        return clanClaro;
    }
  }

  static Color onColorFor(Color color) {
    return color == manada ? Colors.black : Colors.white;
  }
}

class AppTheme {
  const AppTheme._();

  /// Tema por defecto: amarillo de Manada.
  static ThemeData get light => forRama(RamaScout.manada);

  static ThemeData forRama(RamaScout rama) {
    final primary = AppColors.colorForRama(rama);
    return _build(primary, AppColors.onColorFor(primary));
  }

  static ThemeData forAdult() => _build(AppColors.adulto, Colors.white);

  static ThemeData _build(Color primary, Color onPrimary) {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: primary,
      onPrimary: onPrimary,
      secondary: primary,
      onSecondary: onPrimary,
      surfaceTint: primary,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFFAFAF7),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE6E6E0)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDDDDD6)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDDDDD6)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: 2),
        ),
      ),
    );
  }
}
