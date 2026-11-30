import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/placeholder_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder:
          (context, state) => const PlaceholderScreen(
            title: 'Bitácora',
            message: 'Sprint 1: estructura, modelos y base de datos listos.',
            icon: Icons.explore_outlined,
          ),
    ),
    GoRoute(
      path: '/login',
      builder:
          (context, state) => const PlaceholderScreen(
            title: 'Iniciar sesión',
            message: 'El formulario de login se implementa en el Sprint 2.',
            icon: Icons.lock_outline,
          ),
    ),
    GoRoute(
      path: '/joven/inicio',
      builder:
          (context, state) => const PlaceholderScreen(
            title: 'Inicio',
            message: 'Dashboard del joven de Tropa.',
            icon: Icons.home_outlined,
          ),
    ),
    GoRoute(
      path: '/joven/ruta',
      builder:
          (context, state) => const PlaceholderScreen(
            title: 'Mi ruta',
            message: 'Aventurero, Explorador y Pionero.',
            icon: Icons.route_outlined,
          ),
    ),
    GoRoute(
      path: '/joven/perfil',
      builder:
          (context, state) => const PlaceholderScreen(
            title: 'Mi perfil',
            message: 'Perfil del joven.',
            icon: Icons.person_outline,
          ),
    ),
    GoRoute(
      path: '/joven/perfil/editar',
      builder:
          (context, state) => const PlaceholderScreen(
            title: 'Editar perfil',
            message: 'Edición de nombres, apellidos y avatar.',
            icon: Icons.edit_outlined,
          ),
    ),
    GoRoute(
      path: '/joven/perfil/password',
      builder:
          (context, state) => const PlaceholderScreen(
            title: 'Cambiar contraseña',
            message: 'Actualización de contraseña.',
            icon: Icons.password_outlined,
          ),
    ),
    GoRoute(
      path: '/joven/requisito/:pruebaId',
      builder:
          (context, state) => const PlaceholderScreen(
            title: 'Requisito',
            message: 'Detalle del requisito y evidencia.',
            icon: Icons.checklist_outlined,
          ),
    ),
    GoRoute(
      path: '/joven/evidencia/:evidenciaId',
      builder:
          (context, state) => const PlaceholderScreen(
            title: 'Evidencia',
            message: 'Visor de foto o video.',
            icon: Icons.photo_library_outlined,
          ),
    ),
    GoRoute(
      path: '/en-construccion',
      builder:
          (context, state) => const PlaceholderScreen(
            title: 'En construcción',
            message: 'Este módulo estará disponible en una próxima iteración.',
            icon: Icons.construction_outlined,
          ),
    ),
    GoRoute(
      path: '/rama-no-disponible',
      builder:
          (context, state) => const PlaceholderScreen(
            title: 'Rama no disponible',
            message: 'Por ahora Bitácora funciona solo para la rama Tropa.',
            icon: Icons.info_outline,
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
