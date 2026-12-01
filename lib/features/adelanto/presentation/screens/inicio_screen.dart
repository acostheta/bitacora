import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/widgets/profile_avatar.dart';
import '../providers/adelanto_providers.dart';
import '../widgets/stage_insignia.dart';

class InicioScreen extends ConsumerWidget {
  const InicioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider).value;
    final progresoAsync = ref.watch(progresoTropaProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Inicio')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(etapasTropaProvider);
          ref.invalidate(pruebasTropaProvider);
          ref.invalidate(evidenciasJovenProvider);
        },
        child: progresoAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error:
              (error, _) => _InicioError(
                message: AppException.from(error).message,
                onRetry: () => ref.invalidate(progresoTropaProvider),
              ),
          data: (etapas) {
            if (etapas.isEmpty) {
              return const Center(child: Text('No hay etapas disponibles.'));
            }

            final actual = etapas.firstWhere(
              (etapa) => !etapa.completa,
              orElse: () => etapas.last,
            );

            final totalRequeridos = etapas.fold<int>(
              0,
              (total, etapa) => total + etapa.totalRequeridos,
            );
            final requeridosCompletados = etapas.fold<int>(
              0,
              (total, etapa) => total + etapa.requeridosCompletados,
            );
            final gruposCompletos = etapas.fold<int>(
              0,
              (total, etapa) =>
                  total + etapa.grupos.where((grupo) => grupo.completo).length,
            );
            final totalGrupos = etapas.fold<int>(
              0,
              (total, etapa) => total + etapa.grupos.length,
            );

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  children: [
                    ProfileAvatar(profile: profile, radius: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hola, ${profile?.nombres ?? 'joven'}',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Tu ruta de Tropa',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            StageInsignia(etapa: actual.etapa, size: 72),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Etapa actual',
                                    style:
                                        Theme.of(context).textTheme.labelMedium,
                                  ),
                                  Text(
                                    actual.etapa.nombre,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    actual.etapa.esMaximaInsignia
                                        ? 'Requisitos ${actual.requeridosCompletados}/${actual.totalRequeridos}'
                                        : 'Básicos ${actual.basicosCompletados}/${actual.totalBasicos}',
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: actual.porcentaje,
                            minHeight: 8,
                            backgroundColor:
                                Theme.of(
                                  context,
                                ).colorScheme.surfaceContainerHighest,
                            color: AppColors.verde,
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: () => context.go('/joven/ruta'),
                          icon: const Icon(Icons.route_outlined),
                          label: const Text('Continuar mi ruta'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: 'Requisitos',
                        value: '$requeridosCompletados/$totalRequeridos',
                        icon: Icons.checklist_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        label: 'Grupos',
                        value: '$gruposCompletos/$totalGrupos',
                        icon: Icons.groups_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        label: 'Etapas',
                        value:
                            '${etapas.where((etapa) => etapa.completa).length}/${etapas.length}',
                        icon: Icons.flag_outlined,
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        child: Column(
          children: [
            Icon(icon, size: 22, color: AppColors.verde),
            const SizedBox(height: 6),
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(label, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}

class _InicioError extends StatelessWidget {
  const _InicioError({required this.message, required this.onRetry});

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
