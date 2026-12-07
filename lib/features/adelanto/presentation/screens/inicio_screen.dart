import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/widgets/profile_avatar.dart';
import '../../../logros/domain/logros_progreso.dart';
import '../../../logros/presentation/providers/logros_providers.dart';
import '../../domain/clan_progreso.dart';
import '../providers/adelanto_providers.dart';
import '../providers/clan_providers.dart';
import '../providers/rama_seleccionada_provider.dart';
import '../widgets/rama_selector.dart';
import '../widgets/stage_insignia.dart';

class InicioScreen extends ConsumerWidget {
  const InicioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider).value;
    final ramaSeleccionada = ref.watch(ramaSeleccionadaProvider);
    final esClan = ramaSeleccionada == RamaScout.clan;
    final esComunidad = ramaSeleccionada == RamaScout.comunidad;
    final progresoAsync = ref.watch(progresoRamaProvider);
    final indicadoresAsync = ref.watch(logrosProgresoProvider);
    final clanActividadesAsync =
        esClan ? ref.watch(clanActividadesProvider) : null;
    final clanProgresoAsync = esClan ? ref.watch(clanProgresoProvider) : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Inicio')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(etapasRamaProvider);
          ref.invalidate(pruebasRamaProvider);
          ref.invalidate(evidenciasJovenProvider);
          ref.invalidate(clanActividadesProvider);
          ref.invalidate(clanProgresoProvider);
          ref.invalidate(clanEvidenciasJovenProvider);
          ref.invalidate(clanPersonalesJovenProvider);
          ref.invalidate(indicadoresRamaProvider);
          ref.invalidate(logrosJovenProvider);
          ref.invalidate(logrosProgresoProvider);
        },
        child: progresoAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error:
              (error, _) => _InicioError(
                message: AppException.from(error).message,
                onRetry: () => ref.invalidate(progresoRamaProvider),
              ),
          data: (etapas) {
            final actual =
                etapas.isEmpty
                    ? null
                    : etapas.firstWhere(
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
                            'Tu ruta de ${ramaSeleccionada.label}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const RamaSelector(),
                const SizedBox(height: 16),
                if (esComunidad)
                  const _ComunidadCard()
                else if (esClan)
                  _ClanOverviewCard(
                    etapas: etapas.length,
                    subareas:
                        (clanActividadesAsync?.value ?? [])
                            .map((actividad) => actividad.subarea)
                            .toSet()
                            .length,
                    actividades: clanActividadesAsync?.value?.length ?? 0,
                    progreso: etapaClanActual(
                      clanProgresoAsync?.value ?? const [],
                    ),
                  )
                else ...[
                  if (actual == null)
                    _EmptyRamaCard(rama: ramaSeleccionada.label)
                  else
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Etapa actual',
                                        style:
                                            Theme.of(
                                              context,
                                            ).textTheme.labelMedium,
                                      ),
                                      Text(
                                        actual.etapa.nombre,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleLarge?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        actual.etapa.esMaximaInsignia
                                            ? 'Pruebas ${actual.requeridosCompletados}/${actual.totalRequeridos}'
                                            : 'Básicas ${actual.basicosCompletados}/${actual.totalBasicos}',
                                        style:
                                            Theme.of(
                                              context,
                                            ).textTheme.bodyMedium,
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
                                color: Theme.of(context).colorScheme.primary,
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
                          label: 'Pruebas',
                          value: '$requeridosCompletados/$totalRequeridos',
                          icon: Icons.checklist_outlined,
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
                const SizedBox(height: 16),
                _IndicadoresOverviewCard(progreso: indicadoresAsync.value),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EmptyRamaCard extends StatelessWidget {
  const _EmptyRamaCard({required this.rama});

  final String rama;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(
              Icons.hourglass_empty,
              size: 44,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 10),
            Text(
              '$rama todavía no tiene catálogo cargado.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Cuando se cargue, aquí verás la etapa actual y el progreso.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _ComunidadCard extends StatelessWidget {
  const _ComunidadCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.explore_outlined,
              size: 36,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Comunidad no tiene Adelanto Básico',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tu avance se gestiona en Mis logros con los indicadores de logro.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClanOverviewCard extends StatelessWidget {
  const _ClanOverviewCard({
    required this.etapas,
    required this.subareas,
    required this.actividades,
    required this.progreso,
  });

  final int etapas;
  final int subareas;
  final int actividades;
  final ClanProgresoEtapa? progreso;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.explore_outlined,
                  size: 40,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Catálogo compartido de Clan',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Las actividades son comunes a todas las etapas; '
                        'cada etapa define cuántas cumplir.',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (progreso != null) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Etapa actual',
                          style: theme.textTheme.labelMedium,
                        ),
                        Text(
                          progreso!.etapa.nombre,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (progreso!.etapa.esMaximaInsignia)
                    Icon(
                      Icons.military_tech_outlined,
                      color: theme.colorScheme.primary,
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Básicas ${progreso!.basicosValidos}/${progreso!.basicosRequeridos} · '
                'Opcionales ${progreso!.opcionalesValidos}/${progreso!.opcionalesRequeridos}'
                '${progreso!.personalesRequeridos > 0 ? ' · Personales ${progreso!.personalesValidos}/${progreso!.personalesRequeridos}' : ''}',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progreso!.porcentaje,
                  minHeight: 8,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Etapas',
                    value: '$etapas',
                    icon: Icons.flag_outlined,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: 'Subáreas',
                    value: '$subareas',
                    icon: Icons.category_outlined,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: 'Actividades',
                    value: '$actividades',
                    icon: Icons.checklist_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => context.go('/joven/ruta'),
              icon: const Icon(Icons.route_outlined),
              label: const Text('Ver catálogo de Clan'),
            ),
          ],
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
            Icon(icon, size: 22, color: Theme.of(context).colorScheme.primary),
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

class _IndicadoresOverviewCard extends StatelessWidget {
  const _IndicadoresOverviewCard({required this.progreso});

  final LogrosIndicadoresProgreso? progreso;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = progreso;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.emoji_events_outlined,
                  color: theme.colorScheme.primary,
                  size: 28,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Indicadores de Logro',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (data != null)
                  Text(
                    '${(data.porcentajeGlobal * 100).round()}%',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (data == null)
              const LinearProgressIndicator()
            else ...[
              Text(
                '${data.totalCumplidos} de ${data.totalIndicadores} indicadores cumplidos',
                style: theme.textTheme.bodyMedium,
              ),
              if (data.etapaActual != null) ...[
                const SizedBox(height: 2),
                Text(
                  'Etapa actual: ${data.etapaActual!.etapa.nombre}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: data.porcentajeGlobal,
                  minHeight: 8,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => context.go('/joven/logros'),
              icon: const Icon(Icons.emoji_events_outlined),
              label: const Text('Ir a Mis logros'),
            ),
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
