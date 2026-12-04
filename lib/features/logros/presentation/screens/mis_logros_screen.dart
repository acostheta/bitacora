import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../data/models/indicador_logro_model.dart';
import '../../../../data/models/logro_joven_model.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../adelanto/presentation/providers/rama_seleccionada_provider.dart';
import '../../domain/logros_cupos.dart';
import '../../domain/logros_progreso.dart';
import '../providers/logros_providers.dart';
import '../widgets/cupos_widgets.dart';

class MisLogrosScreen extends ConsumerStatefulWidget {
  const MisLogrosScreen({super.key});

  @override
  ConsumerState<MisLogrosScreen> createState() => _MisLogrosScreenState();
}

class _MisLogrosScreenState extends ConsumerState<MisLogrosScreen> {
  String? _etapaSeleccionadaId;

  @override
  Widget build(BuildContext context) {
    final rama = ref.watch(ramaSeleccionadaProvider);
    if (rama != RamaScout.comunidad) {
      return const _MisLogrosCuposView();
    }

    final profile = ref.watch(currentProfileProvider).value;
    final progresoAsync = ref.watch(logrosProgresoProvider);
    final logrosAsync = ref.watch(logrosJovenProvider);
    final controllerState = ref.watch(logroControllerProvider);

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

            final logros = logrosAsync.value ?? const <LogroJovenModel>[];
            final logrosPorIndicador = <String, LogroJovenModel>{
              for (final logro in logros) logro.indicadorId: logro,
            };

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
                    logrosPorIndicador: logrosPorIndicador,
                    onToggle:
                        (indicador, logrado) => _toggle(
                          profile!.id,
                          indicador,
                          logrado,
                          logrosPorIndicador[indicador.id],
                        ),
                    onFechaMeta:
                        (indicador) => _pickFechaMeta(
                          profile!.id,
                          indicador,
                          logrosPorIndicador[indicador.id],
                        ),
                    onNota:
                        (indicador) => _editNota(
                          profile!.id,
                          indicador,
                          logrosPorIndicador[indicador.id],
                        ),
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
    LogroJovenModel? logro,
  ) async {
    if (!logrado && logro == null) return;

    DateTime? fechaReal;
    if (logrado) {
      final now = DateTime.now();
      final selected = await showDatePicker(
        context: context,
        initialDate: logro?.fechaReal ?? now,
        firstDate: DateTime(2000),
        lastDate: DateTime(now.year + 5),
        helpText: 'Fecha real del logro',
        cancelText: 'Cancelar',
        confirmText: 'Aceptar',
      );
      if (selected == null) return;
      fechaReal = selected;
    }

    await _saveMeta(
      jovenId: jovenId,
      indicador: indicador,
      fechaMeta: logro?.fechaMeta,
      fechaReal: fechaReal,
      nota: logro?.nota,
    );
  }

  Future<void> _pickFechaMeta(
    String jovenId,
    IndicadorLogroModel indicador,
    LogroJovenModel? logro,
  ) async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: logro?.fechaMeta ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      helpText: 'Fecha meta del indicador',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (selected == null) return;

    await _saveMeta(
      jovenId: jovenId,
      indicador: indicador,
      fechaMeta: selected,
      fechaReal: logro?.fechaReal,
      nota: logro?.nota,
    );
  }

  Future<void> _editNota(
    String jovenId,
    IndicadorLogroModel indicador,
    LogroJovenModel? logro,
  ) async {
    final controller = TextEditingController(text: logro?.nota ?? '');
    final result = await showDialog<String>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Nota o pruebas'),
            content: TextField(
              controller: controller,
              maxLines: 4,
              maxLength: 500,
              decoration: const InputDecoration(
                hintText: 'Escribe una nota o describe las pruebas.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(controller.text),
                child: const Text('Guardar'),
              ),
            ],
          ),
    );
    controller.dispose();
    if (result == null) return;

    await _saveMeta(
      jovenId: jovenId,
      indicador: indicador,
      fechaMeta: logro?.fechaMeta,
      fechaReal: logro?.fechaReal,
      nota: result,
    );
  }

  Future<void> _saveMeta({
    required String jovenId,
    required IndicadorLogroModel indicador,
    DateTime? fechaMeta,
    DateTime? fechaReal,
    String? nota,
  }) async {
    await ref
        .read(logroControllerProvider.notifier)
        .saveMeta(
          jovenId: jovenId,
          indicadorId: indicador.id,
          fechaMeta: fechaMeta,
          fechaReal: fechaReal,
          nota: nota,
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
    this.unidad = 'indicadores logrados',
  });

  final double porcentaje;
  final int logrados;
  final int total;
  final String? etapaActual;
  final String unidad;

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
                    '$logrados de $total $unidad',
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

class _IndicadorMetaRow extends StatelessWidget {
  const _IndicadorMetaRow({
    required this.indicador,
    required this.logro,
    required this.completado,
    required this.puedeMarcar,
    required this.onToggle,
    required this.onFechaMeta,
    required this.onNota,
  });

  final IndicadorLogroModel indicador;
  final LogroJovenModel? logro;
  final bool completado;
  final bool puedeMarcar;
  final void Function(bool logrado) onToggle;
  final VoidCallback onFechaMeta;
  final VoidCallback onNota;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nota = logro?.nota;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Checkbox(
        value: completado,
        onChanged: puedeMarcar ? (value) => onToggle(value ?? false) : null,
        activeColor: theme.colorScheme.primary,
        visualDensity: VisualDensity.compact,
      ),
      title: Text(indicador.descripcion, style: theme.textTheme.bodyMedium),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Meta: ${_fechaMeta(logro?.fechaMeta)} · Real: ${_fechaReal(logro?.fechaReal)}',
            style: theme.textTheme.bodySmall,
          ),
          if (nota != null && nota.isNotEmpty)
            Text(
              'Nota: $nota',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
        ],
      ),
      trailing:
          puedeMarcar
              ? PopupMenuButton<_MetaAction>(
                tooltip: 'Fechas y nota',
                icon: const Icon(Icons.more_vert),
                onSelected: (value) {
                  switch (value) {
                    case _MetaAction.fechaMeta:
                      onFechaMeta();
                    case _MetaAction.nota:
                      onNota();
                  }
                },
                itemBuilder:
                    (context) => const [
                      PopupMenuItem(
                        value: _MetaAction.fechaMeta,
                        child: Text('Fecha meta'),
                      ),
                      PopupMenuItem(
                        value: _MetaAction.nota,
                        child: Text('Nota o pruebas'),
                      ),
                    ],
              )
              : null,
      onTap: puedeMarcar ? () => onToggle(!completado) : null,
    );
  }
}

enum _MetaAction { fechaMeta, nota }

class _AreaLogroCard extends StatelessWidget {
  const _AreaLogroCard({
    required this.area,
    required this.puedeMarcar,
    required this.logrosPorIndicador,
    required this.onToggle,
    required this.onFechaMeta,
    required this.onNota,
  });

  final LogroAreaProgreso area;
  final bool puedeMarcar;
  final Map<String, LogroJovenModel> logrosPorIndicador;
  final void Function(IndicadorLogroModel indicador, bool logrado) onToggle;
  final void Function(IndicadorLogroModel indicador) onFechaMeta;
  final void Function(IndicadorLogroModel indicador) onNota;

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
            _IndicadorMetaRow(
              indicador: indicador,
              logro: logrosPorIndicador[indicador.id],
              completado: area.completados.contains(indicador.id),
              puedeMarcar: puedeMarcar,
              onToggle: (logrado) => onToggle(indicador, logrado),
              onFechaMeta: () => onFechaMeta(indicador),
              onNota: () => onNota(indicador),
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
  const _EmptyLogros({
    this.title = 'Sin indicadores',
    this.message =
        'Todavía no hay indicadores de logro cargados para esta rama.',
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return _ComingSoon(
      icon: Icons.emoji_events_outlined,
      title: title,
      message: message,
    );
  }
}

String _pct(double value) => '${(value * 100).round()}%';

String _fechaMeta(DateTime? value) =>
    value == null ? 'Sin fecha' : DateFormat('dd/MM/yyyy').format(value);

String _fechaReal(DateTime? value) =>
    value == null ? 'Pendiente' : DateFormat('dd/MM/yyyy').format(value);

class _MisLogrosCuposView extends ConsumerStatefulWidget {
  const _MisLogrosCuposView();

  @override
  ConsumerState<_MisLogrosCuposView> createState() =>
      _MisLogrosCuposViewState();
}

class _MisLogrosCuposViewState extends ConsumerState<_MisLogrosCuposView> {
  String? _etapaSeleccionadaId;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).value;
    final rama = ref.watch(ramaSeleccionadaProvider);
    final cuposAsync = ref.watch(logrosCuposProgresoProvider);
    final indicadoresAsync = ref.watch(logrosProgresoProvider);
    final logrosAsync = ref.watch(logrosJovenProvider);
    final controllerState = ref.watch(logroControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mis logros')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(logrosCuposProgresoProvider);
          ref.invalidate(indicadoresRamaProvider);
          ref.invalidate(logrosJovenProvider);
          ref.invalidate(logrosProgresoProvider);
        },
        child: cuposAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error:
              (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(AppException.from(error).message),
                ),
              ),
          data: (cupos) {
            if (cupos.isEmpty) {
              return const _EmptyLogros(
                title: 'Sin cupos',
                message:
                    'Todavía no hay pruebas o actividades cargadas para esta rama.',
              );
            }

            final actual = _etapaActualCupo(cupos);
            final seleccionada =
                _buscarCupo(cupos, _etapaSeleccionadaId) ?? actual;
            final actualIndex = cupos.indexWhere(
              (item) => item.etapa.id == actual.etapa.id,
            );
            final selectedIndex = cupos.indexWhere(
              (item) => item.etapa.id == seleccionada.etapa.id,
            );

            final totalGlobal = cupos.fold<int>(
              0,
              (total, item) => total + item.totalRequeridos,
            );
            final logradosGlobal = cupos.fold<int>(
              0,
              (total, item) => total + item.completados,
            );
            final porcentajeGlobal =
                totalGlobal == 0 ? 0.0 : logradosGlobal / totalGlobal;

            final puedeEditar =
                profile?.rol == RolUsuario.joven && profile?.rama == rama;
            final puedeMarcarIndicadores =
                puedeEditar &&
                selectedIndex <= actualIndex &&
                !controllerState.isLoading;

            final logros = logrosAsync.value ?? const <LogroJovenModel>[];
            final logrosPorIndicador = <String, LogroJovenModel>{
              for (final logro in logros) logro.indicadorId: logro,
            };
            final indicadores =
                indicadoresAsync.value ?? const <LogroEtapaProgreso>[];
            final indicadorEtapa = _buscarLogro(
              indicadores,
              seleccionada.etapa.id,
            );

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _OverallCard(
                  porcentaje: porcentajeGlobal,
                  logrados: logradosGlobal,
                  total: totalGlobal,
                  etapaActual: actual.etapa.nombre,
                  unidad: 'cupos llenos',
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 154,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: cupos.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final item = cupos[index];
                      return _StageCupoCard(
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
                _SelectedCupoHeader(progreso: seleccionada),
                if (!puedeEditar) ...[
                  const SizedBox(height: 8),
                  const _NoticeCard(
                    icon: Icons.lock_outline,
                    message:
                        'Solo lectura: tu perfil pertenece a otra rama. Puedes ver los logros, pero no editarlos.',
                  ),
                ] else if (selectedIndex > actualIndex) ...[
                  const SizedBox(height: 8),
                  const _NoticeCard(
                    icon: Icons.lock_clock_outlined,
                    message:
                        'Completa la etapa anterior para desbloquear esta etapa.',
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  'Cupos de la etapa',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Cada espacio se llena cuando cumples una prueba o actividad del catálogo. Los cupos pendientes quedan en blanco.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                for (final grupo in seleccionada.grupos)
                  CupoGrupoCard(
                    grupo: grupo,
                    onTap: (cupo) => _abrirCupo(seleccionada.etapa.id, cupo),
                  ),
                const SizedBox(height: 12),
                _IndicadoresLogroSection(
                  progreso: indicadorEtapa,
                  cargando: indicadoresAsync.isLoading,
                  puedeMarcar: puedeMarcarIndicadores,
                  logrosPorIndicador: logrosPorIndicador,
                  onToggle:
                      (indicador, logrado) => _toggle(
                        profile!.id,
                        indicador,
                        logrado,
                        logrosPorIndicador[indicador.id],
                      ),
                  onFechaMeta:
                      (indicador) => _pickFechaMeta(
                        profile!.id,
                        indicador,
                        logrosPorIndicador[indicador.id],
                      ),
                  onNota:
                      (indicador) => _editNota(
                        profile!.id,
                        indicador,
                        logrosPorIndicador[indicador.id],
                      ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Los indicadores de logro son una guía adicional de crecimiento. Los cupos de la etapa se calculan con las pruebas y actividades cumplidas.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  LogroCupoEtapa _etapaActualCupo(List<LogroCupoEtapa> progreso) {
    for (final item in progreso) {
      if (!item.completa) return item;
    }
    return progreso.last;
  }

  LogroCupoEtapa? _buscarCupo(List<LogroCupoEtapa> progreso, String? etapaId) {
    if (etapaId == null) return null;
    for (final item in progreso) {
      if (item.etapa.id == etapaId) return item;
    }
    return null;
  }

  LogroEtapaProgreso? _buscarLogro(
    List<LogroEtapaProgreso> progreso,
    String etapaId,
  ) {
    for (final item in progreso) {
      if (item.etapa.id == etapaId) return item;
    }
    return null;
  }

  Future<void> _abrirCupo(String etapaId, LogroCupo cupo) async {
    if (!cupo.completado) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Este espacio se llena cuando cumplas una prueba del catálogo.',
          ),
          action: SnackBarAction(
            label: 'Ver mi ruta',
            onPressed: () => context.go('/joven/ruta'),
          ),
        ),
      );
      return;
    }

    final referenciaId = cupo.referenciaId;
    if (referenciaId == null) return;

    switch (cupo.tipo) {
      case LogroCupoTipo.prueba:
        await context.push('/joven/prueba/$referenciaId');
      case LogroCupoTipo.clanActividad:
        await context.push('/joven/clan/$etapaId/actividad/$referenciaId');
      case LogroCupoTipo.clanPersonal:
        await context.push('/joven/clan/$etapaId/personal/$referenciaId');
      case null:
        break;
    }
  }

  Future<void> _toggle(
    String jovenId,
    IndicadorLogroModel indicador,
    bool logrado,
    LogroJovenModel? logro,
  ) async {
    if (!logrado && logro == null) return;

    DateTime? fechaReal;
    if (logrado) {
      final now = DateTime.now();
      final selected = await showDatePicker(
        context: context,
        initialDate: logro?.fechaReal ?? now,
        firstDate: DateTime(2000),
        lastDate: DateTime(now.year + 5),
        helpText: 'Fecha real del logro',
        cancelText: 'Cancelar',
        confirmText: 'Aceptar',
      );
      if (selected == null) return;
      fechaReal = selected;
    }

    await _saveMeta(
      jovenId: jovenId,
      indicador: indicador,
      fechaMeta: logro?.fechaMeta,
      fechaReal: fechaReal,
      nota: logro?.nota,
    );
  }

  Future<void> _pickFechaMeta(
    String jovenId,
    IndicadorLogroModel indicador,
    LogroJovenModel? logro,
  ) async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: logro?.fechaMeta ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      helpText: 'Fecha meta del indicador',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (selected == null) return;

    await _saveMeta(
      jovenId: jovenId,
      indicador: indicador,
      fechaMeta: selected,
      fechaReal: logro?.fechaReal,
      nota: logro?.nota,
    );
  }

  Future<void> _editNota(
    String jovenId,
    IndicadorLogroModel indicador,
    LogroJovenModel? logro,
  ) async {
    final controller = TextEditingController(text: logro?.nota ?? '');
    final result = await showDialog<String>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Nota o pruebas'),
            content: TextField(
              controller: controller,
              maxLines: 4,
              maxLength: 500,
              decoration: const InputDecoration(
                hintText: 'Escribe una nota o describe las pruebas.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(controller.text),
                child: const Text('Guardar'),
              ),
            ],
          ),
    );
    controller.dispose();
    if (result == null) return;

    await _saveMeta(
      jovenId: jovenId,
      indicador: indicador,
      fechaMeta: logro?.fechaMeta,
      fechaReal: logro?.fechaReal,
      nota: result,
    );
  }

  Future<void> _saveMeta({
    required String jovenId,
    required IndicadorLogroModel indicador,
    DateTime? fechaMeta,
    DateTime? fechaReal,
    String? nota,
  }) async {
    await ref
        .read(logroControllerProvider.notifier)
        .saveMeta(
          jovenId: jovenId,
          indicadorId: indicador.id,
          fechaMeta: fechaMeta,
          fechaReal: fechaReal,
          nota: nota,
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

class _StageCupoCard extends StatelessWidget {
  const _StageCupoCard({
    required this.progreso,
    required this.seleccionada,
    required this.onTap,
  });

  final LogroCupoEtapa progreso;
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
                  '${progreso.completados}/${progreso.totalRequeridos} cupos',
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

class _SelectedCupoHeader extends StatelessWidget {
  const _SelectedCupoHeader({required this.progreso});

  final LogroCupoEtapa progreso;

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
              '${progreso.completados} de ${progreso.totalRequeridos} cupos llenos',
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

class _IndicadoresLogroSection extends StatelessWidget {
  const _IndicadoresLogroSection({
    required this.progreso,
    required this.cargando,
    required this.puedeMarcar,
    required this.logrosPorIndicador,
    required this.onToggle,
    required this.onFechaMeta,
    required this.onNota,
  });

  final LogroEtapaProgreso? progreso;
  final bool cargando;
  final bool puedeMarcar;
  final Map<String, LogroJovenModel> logrosPorIndicador;
  final void Function(IndicadorLogroModel indicador, bool logrado) onToggle;
  final void Function(IndicadorLogroModel indicador) onFechaMeta;
  final void Function(IndicadorLogroModel indicador) onNota;

  @override
  Widget build(BuildContext context) {
    if (cargando && progreso == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (progreso == null || progreso!.areas.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: ExpansionTile(
        title: const Text('Indicadores de logro'),
        subtitle: Text(
          '${progreso!.logrados} de ${progreso!.total} · Guía adicional',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final area in progreso!.areas)
            _AreaLogroCard(
              area: area,
              puedeMarcar: puedeMarcar,
              logrosPorIndicador: logrosPorIndicador,
              onToggle: onToggle,
              onFechaMeta: onFechaMeta,
              onNota: onNota,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
            child: Text(
              'Marca los indicadores cuando consideres que los has logrado. Son una guía adicional y no llenan los cupos.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
