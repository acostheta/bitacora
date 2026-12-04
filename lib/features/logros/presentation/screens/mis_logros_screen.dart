import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../data/models/indicador_logro_model.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../adelanto/presentation/providers/rama_seleccionada_provider.dart';
import '../../domain/logros_progreso.dart';
import '../providers/logros_providers.dart';

class MisLogrosScreen extends ConsumerStatefulWidget {
  const MisLogrosScreen({super.key});

  @override
  ConsumerState<MisLogrosScreen> createState() => _MisLogrosScreenState();
}

class _MisLogrosScreenState extends ConsumerState<MisLogrosScreen> {
  String? _etapaSeleccionadaId;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).value;
    final rama = ref.watch(ramaSeleccionadaProvider);
    final progresoAsync = ref.watch(logrosProgresoProvider);
    final controllerState = ref.watch(logroControllerProvider);

    if (rama == RamaScout.comunidad) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mis logros')),
        body: const _ComingSoon(
          icon: Icons.emoji_events_outlined,
          title: 'Comunidad',
          message:
              'Los indicadores de logro de Comunidad estarán disponibles próximamente.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Mis logros')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(indicadoresRamaProvider);
          ref.invalidate(logrosJovenProvider);
          ref.invalidate(logrosProgresoProvider);
        },
        child: progresoAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error:
              (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(AppException.from(error).message),
                ),
              ),
          data: (progreso) {
            if (progreso.isEmpty) {
              return const _EmptyLogros();
            }

            final actual = etapaLogroActual(progreso);
            final seleccionada =
                _buscar(progreso, _etapaSeleccionadaId) ??
                actual ??
                progreso.first;
            final actualIndex = progreso.indexWhere(
              (item) => item.etapa.id == actual?.etapa.id,
            );
            final selectedIndex = progreso.indexWhere(
              (item) => item.etapa.id == seleccionada.etapa.id,
            );

            final totalGlobal = progreso.fold<int>(
              0,
              (total, item) => total + item.total,
            );
            final logradosGlobal = progreso.fold<int>(
              0,
              (total, item) => total + item.logrados,
            );
            final porcentajeGlobal =
                totalGlobal == 0 ? 0.0 : logradosGlobal / totalGlobal;

            final puedeEditar =
                profile?.rol == RolUsuario.joven && profile?.rama == rama;
            final puedeMarcar =
                puedeEditar &&
                profile != null &&
                selectedIndex <= actualIndex &&
                !controllerState.isLoading;

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _OverallCard(
                  porcentaje: porcentajeGlobal,
                  logrados: logradosGlobal,
                  total: totalGlobal,
                  etapaActual: actual?.etapa.nombre,
                ),
                if (actual != null) ...[
                  const SizedBox(height: 12),
                  _ActualStageCard(progreso: actual),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  height: 154,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: progreso.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final item = progreso[index];
                      return _StageLogroCard(
                        progreso: item,
                        seleccionada: item.etapa.id == seleccionada.etapa.id,
                        onTap:
                            () => setState(
                              () => _etapaSeleccionadaId = item.etapa.id,
                            ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                _SelectedStageHeader(progreso: seleccionada),
                if (!puedeEditar) ...[
                  const SizedBox(height: 8),
                  const _NoticeCard(
                    icon: Icons.lock_outline,
                    message:
                        'Solo lectura: tu perfil pertenece a otra rama. Puedes ver los indicadores, pero no marcarlos.',
                  ),
                ] else if (selectedIndex > actualIndex) ...[
                  const SizedBox(height: 8),
                  const _NoticeCard(
                    icon: Icons.lock_clock_outlined,
                    message:
                        'Completa la etapa anterior para desbloquear esta etapa.',
                  ),
                ],
                const SizedBox(height: 8),
                for (final area in seleccionada.areas)
                  _AreaLogroCard(
                    area: area,
                    puedeMarcar: puedeMarcar,
                    onToggle:
                        (indicador, logrado) =>
                            _toggle(profile!.id, indicador, logrado),
                  ),
                const SizedBox(height: 12),
                Text(
                  'Los indicadores son una guía de crecimiento. Marca cada uno cuando consideres que lo has logrado.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  LogroEtapaProgreso? _buscar(
    List<LogroEtapaProgreso> progreso,
    String? etapaId,
  ) {
    if (etapaId == null) return null;
    for (final item in progreso) {
      if (item.etapa.id == etapaId) return item;
    }
    return null;
  }

  Future<void> _toggle(
    String jovenId,
    IndicadorLogroModel indicador,
    bool logrado,
  ) async {
    await ref
        .read(logroControllerProvider.notifier)
        .setLogro(
          jovenId: jovenId,
          indicadorId: indicador.id,
          logrado: logrado,
        );

    if (!mounted) return;
    final error = ref.read(logroControllerProvider).error;
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppException.from(error).message)));
    }
  }
}

class _OverallCard extends StatelessWidget {
  const _OverallCard({
    required this.porcentaje,
    required this.logrados,
    required this.total,
    required this.etapaActual,
  });

  final double porcentaje;
  final int logrados;
  final int total;
  final String? etapaActual;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            SizedBox(
              width: 96,
              height: 96,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: porcentaje,
                      strokeWidth: 9,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  Text(
                    _pct(porcentaje),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Progreso general',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$logrados de $total indicadores logrados',
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (etapaActual != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Etapa actual: $etapaActual',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: porcentaje,
                      minHeight: 8,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      color: theme.colorScheme.primary,
                    ),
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

class _ActualStageCard extends StatelessWidget {
  const _ActualStageCard({required this.progreso});

  final LogroEtapaProgreso progreso;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Etapa actual', style: theme.textTheme.labelMedium),
                      Text(
                        progreso.etapa.nombre,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                if (progreso.completa)
                  Icon(Icons.check_circle, color: theme.colorScheme.primary),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${progreso.logrados} de ${progreso.total} indicadores · ${_pct(progreso.porcentaje)}',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progreso.porcentaje,
                minHeight: 9,
                backgroundColor: theme.colorScheme.surface,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StageLogroCard extends StatelessWidget {
  const _StageLogroCard({
    required this.progreso,
    required this.seleccionada,
    required this.onTap,
  });

  final LogroEtapaProgreso progreso;
  final bool seleccionada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 176,
      child: Card(
        margin: EdgeInsets.zero,
        color: seleccionada ? theme.colorScheme.primaryContainer : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color:
                seleccionada
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outlineVariant,
            width: seleccionada ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        progreso.etapa.nombre,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (progreso.completa)
                      Icon(
                        Icons.check_circle,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                  ],
                ),
                const Spacer(),
                Text(
                  _pct(progreso.porcentaje),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.primary,
                  ),
                ),
                Text(
                  '${progreso.logrados}/${progreso.total} indicadores',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progreso.porcentaje,
                    minHeight: 6,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectedStageHeader extends StatelessWidget {
  const _SelectedStageHeader({required this.progreso});

  final LogroEtapaProgreso progreso;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    progreso.etapa.nombre,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  _pct(progreso.porcentaje),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${progreso.logrados} de ${progreso.total} indicadores logrados',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progreso.porcentaje,
                minHeight: 7,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AreaLogroCard extends StatelessWidget {
  const _AreaLogroCard({
    required this.area,
    required this.puedeMarcar,
    required this.onToggle,
  });

  final LogroAreaProgreso area;
  final bool puedeMarcar;
  final void Function(IndicadorLogroModel indicador, bool logrado) onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        title: Text(
          area.area,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${area.logrados}/${area.total} · ${_pct(area.porcentaje)}',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  value: area.porcentaje,
                  minHeight: 5,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final indicador in area.indicadores)
            Builder(
              builder: (context) {
                final logrado = area.completados.contains(indicador.id);
                return CheckboxListTile(
                  value: logrado,
                  onChanged:
                      puedeMarcar
                          ? (value) => onToggle(indicador, value ?? false)
                          : null,
                  controlAffinity: ListTileControlAffinity.leading,
                  dense: true,
                  activeColor: theme.colorScheme.primary,
                  title: Text(
                    indicador.descripcion,
                    style: theme.textTheme.bodyMedium,
                  ),
                  subtitle: Text(logrado ? 'Logrado' : 'Pendiente'),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(child: ListTile(leading: Icon(icon), title: Text(message)));
  }
}

class _ComingSoon extends StatelessWidget {
  const _ComingSoon({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _EmptyLogros extends StatelessWidget {
  const _EmptyLogros();

  @override
  Widget build(BuildContext context) {
    return const _ComingSoon(
      icon: Icons.emoji_events_outlined,
      title: 'Sin indicadores',
      message: 'Todavía no hay indicadores de logro cargados para esta rama.',
    );
  }
}

String _pct(double value) => '${(value * 100).round()}%';
