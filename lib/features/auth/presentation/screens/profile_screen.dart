import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../data/models/subgrupo_model.dart';
import '../../../../data/models/user_profile_model.dart';
import '../../../usuarios_admin/presentation/providers/subgrupo_providers.dart';
import '../providers/auth_providers.dart';
import '../widgets/profile_avatar.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (error, _) => _ProfileError(
              message: AppException.from(error).message,
              onRetry: () => ref.invalidate(currentProfileProvider),
            ),
        data: (profile) {
          if (profile == null) {
            return const Center(child: Text('No se encontró el perfil.'));
          }
          return _ProfileBody(profile: profile);
        },
      ),
    );
  }
}

class _ProfileBody extends ConsumerWidget {
  const _ProfileBody({required this.profile});

  final UserProfileModel profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(currentProfileProvider),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  ProfileAvatar(profile: profile, radius: 48),
                  const SizedBox(height: 16),
                  Text(
                    profile.nombreCompleto,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    profile.email,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  Chip(label: Text(profile.rol.label)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _InfoTile(
                  icon: Icons.flag_outlined,
                  label: 'Rama',
                  value: profile.rama?.label ?? 'Sin asignar',
                ),
                const Divider(height: 1),
                _InfoTile(
                  icon: Icons.cake_outlined,
                  label: 'Nacimiento',
                  value:
                      profile.fechaNacimiento == null
                          ? 'Sin registrar'
                          : DateFormat(
                            'dd/MM/yyyy',
                          ).format(profile.fechaNacimiento!),
                ),
                const Divider(height: 1),
                _SubgrupoTile(profile: profile),
                const Divider(height: 1),
                _InfoTile(
                  icon: Icons.verified_user_outlined,
                  label: 'Estado',
                  value: profile.activo ? 'Activo' : 'Pendiente',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => context.push('/joven/perfil/editar'),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Editar perfil'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => context.push('/joven/perfil/password'),
            icon: const Icon(Icons.password_outlined),
            label: const Text('Cambiar contraseña'),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed:
                authState.isLoading
                    ? null
                    : () => _confirmSignOut(context, ref),
            icon:
                authState.isLoading
                    ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                    : const Icon(Icons.logout),
            label: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Cerrar sesión'),
            content: const Text('¿Quieres salir de tu cuenta?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Cerrar sesión'),
              ),
            ],
          ),
    );

    if (confirmed != true) return;
    await ref.read(authControllerProvider.notifier).signOut();

    if (!context.mounted) return;
    final error = ref.read(authControllerProvider).error;
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppException.from(error).message)));
    }
  }
}

class _SubgrupoTile extends ConsumerWidget {
  const _SubgrupoTile({required this.profile});

  final UserProfileModel profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = profile.subgrupoId;
    final label = profile.rama == RamaScout.tropa ? 'Patrulla' : 'Equipo';

    if (id == null) {
      return _InfoTile(
        icon: Icons.groups_outlined,
        label: label,
        value: 'Sin asignar',
      );
    }

    final subgrupoAsync = ref.watch(subgrupoByIdProvider(id));
    return _InfoTile(
      icon: Icons.groups_outlined,
      label: label,
      value: subgrupoAsync.when(
        data: (SubgrupoModel? subgrupo) => subgrupo?.nombre ?? 'Sin asignar',
        loading: () => 'Cargando...',
        error: (_, __) => 'No disponible',
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value),
    );
  }
}

class _ProfileError extends StatelessWidget {
  const _ProfileError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('Reintentar')),
          ],
        ),
      ),
    );
  }
}
