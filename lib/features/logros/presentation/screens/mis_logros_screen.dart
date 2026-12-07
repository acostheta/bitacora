import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../adelanto/presentation/providers/rama_seleccionada_provider.dart';
import '../../domain/logros_progreso.dart';
import '../providers/logros_providers.dart';

enum _FiltroEstado { todos, disponibles, reservados, cumplidos }

class MisLogrosScreen extends ConsumerStatefulWidget {
  const MisLogrosScreen({super.key});

  @override
  ConsumerState<MisLogrosScreen> createState() => _MisLogrosScreenState();
}

class _MisLogrosScreenState extends ConsumerState<MisLogrosScreen> {
  String? _etapaSeleccionadaId;
  String? _areaSeleccionada;
  _FiltroEstado _filtroEstado = _FiltroEstado.todos;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).value;
    final rama = ref.watch(ramaSeleccionadaProvider);
    final progresoAsync = ref.watch(logrosProgresoProvider);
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
            if (progreso.etapas.isEmpty || progreso.catalogo.isEmpty) {
              return const _EmptyLogros();
            }

            final actual = progreso.etapaActual;
            final seleccionada =
                _buscarEtapa(progreso.etapas, _etapaSeleccionadaId) ??
                actual ??
                progreso.etapas.first;
            final actualIndex = progreso.etapaActualIndex;
            final selectedIndex = progreso.etapas.indexWhere(
              (item) => item.etapa.id == seleccionada.etapa.id,
            );
            final puedeEditar =
                profile?.rol == RolUsuario.joven && profile?.rama == rama;
            final bloqueado = !puedeEditar || controllerState.isLoading;

            final visibles =
                progreso.catalogo.where((item) {
                  if (_areaSeleccionada != null &&
                      item.indicador.area != _areaSeleccionada) {
                    return false;
                  }
                  switch (_filtroEstado) {
                    case _FiltroEstado.disponibles:
                      return !item.asignado;
                    case _FiltroEstado.reservados:
                      return item.asignado && !item.cumplido;
                    case _FiltroEstado.cumplidos:
                      return item.cumplido;
                    case _FiltroEstado.todos:
                      return true;
                  }
                }).toList();

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _OverallCard(progreso: progreso),
                const SizedBox(height: 14),
                SizedBox(
                  height: 166,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: progreso.etapas.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final item = progreso.etapas[index];
                      return _StageCard(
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
                _StageHeader(
                  progreso: seleccionada,
                  esActual: seleccionada.etapa.id == actual?.etapa.id,
                  esFutura: selectedIndex > actualIndex,
                ),
                if (!puedeEditar) ...[
                  const SizedBox(height: 8),
                  const _NoticeCard(
                    icon: Icons.lock_outline,
                    message:
                        'Solo lectura: tu perfil pertenece a otra rama. Puedes ver los indicadores, pero no editarlos.',
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  'Catálogo de indicadores',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Elige del catálogo completo de tu unidad los indicadores que quieres cumplir para cada etapa.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                _Filtros(
                  areas: progreso.areas,
                  areaSeleccionada: _areaSeleccionada,
                  filtroEstado: _filtroEstado,
                  onArea: (value) => setState(() => _areaSeleccionada = value),
                  onEstado: (value) => setState(() => _filtroEstado = value),
                ),
                const SizedBox(height: 10),
                if (visibles.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(18),
                      child: Text(
                        'No hay indicadores con este filtro.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  for (final item in visibles)
                    _IndicadorTile(
                      item: item,
                      progreso: progreso,
                      etapaActualId: actual?.etapa.id,
                      puedeEditar: puedeEditar && !bloqueado,
                      onAsignar:
                          () => _abrirFormulario(
                            item: item,
                            progreso: progreso,
                            etapaInicialId: seleccionada.etapa.id,
                          ),
                      onMarcar: () => _marcarLogrado(item, progreso),
                      onEditar:
                          () => _abrirFormulario(
                            item: item,
                            progreso: progreso,
                            etapaInicialId:
                                item.etapaId ?? seleccionada.etapa.id,
                          ),
                      onDesmarcar: () => _desmarcar(item),
                      onQuitar: () => _quitar(item),
                    ),
                const SizedBox(height: 12),
                Text(
                  'Los indicadores son independientes de las pruebas de Adelanto Básico. Esas pruebas se trabajan en Mi ruta.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  LogroIndicadoresEtapa? _buscarEtapa(
    List<LogroIndicadoresEtapa> etapas,
    String? etapaId,
  ) {
    if (etapaId == null) return null;
    for (final item in etapas) {
      if (item.etapa.id == etapaId) return item;
    }
    return null;
  }

  String _etapaInicial(
    IndicadorEstado item,
    LogrosIndicadoresProgreso progreso,
    String etapaInicialId,
  ) {
    final logroEtapa = item.logro?.etapaId;
    if (logroEtapa != null) return logroEtapa;
    final seleccionada = _buscarEtapa(progreso.etapas, etapaInicialId);
    if (seleccionada != null && seleccionada.asignados < seleccionada.meta) {
      return seleccionada.etapa.id;
    }
    final actual = progreso.etapaActual;
    if (actual != null && actual.asignados < actual.meta) {
      return actual.etapa.id;
    }
    for (final etapa in progreso.etapas) {
      if (etapa.asignados < etapa.meta) return etapa.etapa.id;
    }
    return progreso.etapas.first.etapa.id;
  }

  Future<void> _abrirFormulario({
    required IndicadorEstado item,
    required LogrosIndicadoresProgreso progreso,
    required String etapaInicialId,
  }) async {
    final inicial = _etapaInicial(item, progreso, etapaInicialId);
    final resultado = await showDialog<_LogroFormResult>(
      context: context,
      builder:
          (context) => _LogroFormDialog(
            item: item,
            progreso: progreso,
            etapaInicialId: inicial,
          ),
    );
    if (resultado == null) return;

    await _guardar(
      item: item,
      etapaId: resultado.etapaId,
      fechaMeta: resultado.fechaMeta,
      fechaReal: resultado.fechaReal,
      nota: resultado.nota,
    );
  }

  Future<void> _marcarLogrado(
    IndicadorEstado item,
    LogrosIndicadoresProgreso progreso,
  ) async {
    final etapa = _buscarEtapa(progreso.etapas, item.etapaId);
    if (etapa == null) return;
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: item.logro?.fechaReal ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      helpText: 'Fecha real del indicador',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (selected == null) return;

    await _guardar(
      item: item,
      etapaId: etapa.etapa.id,
      fechaMeta: item.logro?.fechaMeta,
      fechaReal: selected,
      nota: item.logro?.nota,
    );
  }

  Future<void> _desmarcar(IndicadorEstado item) async {
    final logro = item.logro;
    if (logro == null || !item.cumplido) return;
    final confirmado = await _confirmar(
      titulo: 'Desmarcar indicador',
      mensaje:
          'Si desmarcas este indicador, la etapa puede reabrirse y las etapas posteriores quedarán bloqueadas hasta completarla de nuevo. ¿Continuar?',
      accion: 'Desmarcar',
    );
    if (!confirmado) return;

    await _guardar(
      item: item,
      etapaId: logro.etapaId,
      fechaMeta: logro.fechaMeta,
      fechaReal: null,
      nota: logro.nota,
    );
  }

  Future<void> _quitar(IndicadorEstado item) async {
    final logro = item.logro;
    if (logro == null) return;
    final confirmado = await _confirmar(
      titulo: 'Quitar de la etapa',
      mensaje:
          'El indicador volverá a quedar disponible en el catálogo y liberará un espacio de la etapa. ¿Continuar?',
      accion: 'Quitar',
    );
    if (!confirmado) return;

    await ref
        .read(logroControllerProvider.notifier)
        .deleteLogro(jovenId: logro.jovenId, indicadorId: logro.indicadorId);
    if (!mounted) return;
    final error = ref.read(logroControllerProvider).error;
    if (error != null) {
      _mostrarError(error);
    }
  }

  Future<void> _guardar({
    required IndicadorEstado item,
    required String etapaId,
    DateTime? fechaMeta,
    DateTime? fechaReal,
    String? nota,
  }) async {
    final jovenId = ref.read(currentProfileProvider).value?.id;
    if (jovenId == null) return;

    await ref
        .read(logroControllerProvider.notifier)
        .saveLogro(
          jovenId: jovenId,
          indicadorId: item.indicador.id,
          etapaId: etapaId,
          fechaMeta: fechaMeta,
          fechaReal: fechaReal,
          nota: nota,
        );
    if (!mounted) return;
    final error = ref.read(logroControllerProvider).error;
    if (error != null) {
      _mostrarError(error);
    }
  }

  void _mostrarError(Object error) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(AppException.from(error).message)));
  }

  Future<bool> _confirmar({
    required String titulo,
    required String mensaje,
    required String accion,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(titulo),
            content: Text(mensaje),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(accion),
              ),
            ],
          ),
    );
    return result == true;
  }
}

class _OverallCard extends StatelessWidget {
  const _OverallCard({required this.progreso});

  final LogrosIndicadoresProgreso progreso;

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
                      value: progreso.porcentajeGlobal,
                      strokeWidth: 9,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  Text(
                    _pct(progreso.porcentajeGlobal),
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
                    'Progreso de indicadores',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${progreso.totalCumplidos} de ${progreso.totalIndicadores} indicadores cumplidos',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Asignados: ${progreso.totalAsignados} de ${progreso.totalIndicadores}',
                    style: theme.textTheme.bodySmall,
                  ),
                  if (progreso.etapaActual != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Etapa actual: ${progreso.etapaActual!.etapa.nombre}',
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
                      value: progreso.porcentajeGlobal,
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

class _StageCard extends StatelessWidget {
  const _StageCard({
    required this.progreso,
    required this.seleccionada,
    required this.onTap,
  });

  final LogroIndicadoresEtapa progreso;
  final bool seleccionada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 184,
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
                  '${progreso.cumplidos}/${progreso.meta} indicadores',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 2),
                Text(
                  'Reservados: ${progreso.asignados}/${progreso.meta}',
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

class _StageHeader extends StatelessWidget {
  const _StageHeader({
    required this.progreso,
    required this.esActual,
    required this.esFutura,
  });

  final LogroIndicadoresEtapa progreso;
  final bool esActual;
  final bool esFutura;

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
              '${progreso.cumplidos} de ${progreso.meta} indicadores cumplidos · ${progreso.asignados} reservados',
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
            if (esActual) ...[
              const SizedBox(height: 6),
              Text(
                'Etapa actual: puedes reservar y marcar indicadores como cumplidos.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ] else if (esFutura) ...[
              const SizedBox(height: 6),
              Text(
                'Etapa futura: puedes reservar indicadores con fecha meta. Se completará cuando sea la etapa actual.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Filtros extends StatelessWidget {
  const _Filtros({
    required this.areas,
    required this.areaSeleccionada,
    required this.filtroEstado,
    required this.onArea,
    required this.onEstado,
  });

  final List<String> areas;
  final String? areaSeleccionada;
  final _FiltroEstado filtroEstado;
  final void Function(String?) onArea;
  final void Function(_FiltroEstado) onEstado;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            ChoiceChip(
              label: const Text('Todas las áreas'),
              selected: areaSeleccionada == null,
              onSelected: (_) => onArea(null),
            ),
            for (final area in areas)
              ChoiceChip(
                label: Text(area),
                selected: areaSeleccionada == area,
                onSelected: (_) => onArea(area),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final filtro in _FiltroEstado.values)
              ChoiceChip(
                label: Text(_etiquetaFiltro(filtro)),
                selected: filtroEstado == filtro,
                onSelected: (_) => onEstado(filtro),
              ),
          ],
        ),
      ],
    );
  }
}

class _IndicadorTile extends StatelessWidget {
  const _IndicadorTile({
    required this.item,
    required this.progreso,
    required this.etapaActualId,
    required this.puedeEditar,
    required this.onAsignar,
    required this.onMarcar,
    required this.onEditar,
    required this.onDesmarcar,
    required this.onQuitar,
  });

  final IndicadorEstado item;
  final LogrosIndicadoresProgreso progreso;
  final String? etapaActualId;
  final bool puedeEditar;
  final VoidCallback onAsignar;
  final VoidCallback onMarcar;
  final VoidCallback onEditar;
  final VoidCallback onDesmarcar;
  final VoidCallback onQuitar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final logro = item.logro;
    final etapa = _etapaDe(progreso, logro?.etapaId);
    final esActual = etapa?.etapa.id == etapaActualId;
    final esFutura =
        etapa != null && etapa.etapa.id != etapaActualId && !item.cumplido;
    final estado =
        item.cumplido
            ? 'Cumplido en ${etapa?.etapa.nombre ?? 'una etapa'}'
            : item.asignado
            ? 'Reservado para ${etapa?.etapa.nombre ?? 'una etapa'}'
            : 'Disponible';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.indicador.area,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.indicador.descripcion,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                if (puedeEditar && item.asignado)
                  PopupMenuButton<_AccionIndicador>(
                    tooltip: 'Acciones',
                    onSelected: (value) {
                      switch (value) {
                        case _AccionIndicador.editar:
                          onEditar();
                        case _AccionIndicador.desmarcar:
                          onDesmarcar();
                        case _AccionIndicador.quitar:
                          onQuitar();
                      }
                    },
                    itemBuilder:
                        (context) => [
                          const PopupMenuItem(
                            value: _AccionIndicador.editar,
                            child: Text('Editar fechas y nota'),
                          ),
                          if (item.cumplido)
                            const PopupMenuItem(
                              value: _AccionIndicador.desmarcar,
                              child: Text('Desmarcar'),
                            ),
                          if (item.asignado)
                            const PopupMenuItem(
                              value: _AccionIndicador.quitar,
                              child: Text('Quitar de la etapa'),
                            ),
                        ],
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(estado),
                  avatar:
                      item.cumplido ? const Icon(Icons.check, size: 16) : null,
                ),
                if (logro?.fechaMeta != null)
                  Text(
                    'Meta: ${_fecha(logro!.fechaMeta)}',
                    style: theme.textTheme.bodySmall,
                  ),
                if (logro?.fechaReal != null)
                  Text(
                    'Real: ${_fecha(logro!.fechaReal)}',
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
            if (logro?.nota != null && logro!.nota!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Nota: ${logro.nota}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (puedeEditar) ...[
              const SizedBox(height: 8),
              if (!item.asignado)
                FilledButton.tonalIcon(
                  onPressed: onAsignar,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Asignar a una etapa'),
                )
              else if (esActual && !item.cumplido)
                FilledButton.icon(
                  onPressed: onMarcar,
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Marcar logrado'),
                )
              else if (esFutura)
                OutlinedButton.icon(
                  onPressed: onEditar,
                  icon: const Icon(Icons.event_outlined, size: 18),
                  label: const Text('Editar reserva'),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

enum _AccionIndicador { editar, desmarcar, quitar }

class _LogroFormDialog extends StatefulWidget {
  const _LogroFormDialog({
    required this.item,
    required this.progreso,
    required this.etapaInicialId,
  });

  final IndicadorEstado item;
  final LogrosIndicadoresProgreso progreso;
  final String etapaInicialId;

  @override
  State<_LogroFormDialog> createState() => _LogroFormDialogState();
}

class _LogroFormDialogState extends State<_LogroFormDialog> {
  late String _etapaId;
  DateTime? _fechaMeta;
  DateTime? _fechaReal;
  late final TextEditingController _notaController;

  @override
  void initState() {
    super.initState();
    final logro = widget.item.logro;
    _etapaId = logro?.etapaId ?? widget.etapaInicialId;
    _fechaMeta = logro?.fechaMeta;
    _fechaReal = logro?.fechaReal;
    _notaController = TextEditingController(text: logro?.nota ?? '');
  }

  @override
  void dispose() {
    _notaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final etapas = _etapasDisponibles();
    final etapa = _etapaPorId(widget.progreso, _etapaId);
    final esActual = _etapaId == widget.progreso.etapaActual?.etapa.id;
    final logro = widget.item.logro;
    final completado = logro?.fechaReal != null;
    final puedeFechaReal = esActual || completado;

    return AlertDialog(
      title: const Text('Indicador de logro'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.item.indicador.area,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.item.indicador.descripcion,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 14),
              if (completado)
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Etapa',
                    border: OutlineInputBorder(),
                  ),
                  child: Text(etapa?.etapa.nombre ?? 'Etapa'),
                )
              else
                DropdownButtonFormField<String>(
                  value: _etapaId,
                  decoration: const InputDecoration(
                    labelText: 'Etapa',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final item in etapas)
                      DropdownMenuItem(
                        value: item.etapa.id,
                        child: Text(
                          '${item.etapa.nombre} (${item.asignados}/${item.meta})',
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _etapaId = value;
                      if (value != widget.progreso.etapaActual?.etapa.id &&
                          !completado) {
                        _fechaReal = null;
                      }
                    });
                  },
                ),
              if (etapa != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Reservados: ${etapa.asignados} de ${etapa.meta}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 10),
              _FechaField(
                label: 'Fecha meta',
                value: _fechaMeta,
                onPick: () => _elegirFecha(meta: true),
                onClear:
                    _fechaMeta == null
                        ? null
                        : () => setState(() => _fechaMeta = null),
              ),
              if (puedeFechaReal) ...[
                const SizedBox(height: 8),
                _FechaField(
                  label: 'Fecha real',
                  value: _fechaReal,
                  onPick: () => _elegirFecha(meta: false),
                  onClear:
                      completado
                          ? null
                          : _fechaReal == null
                          ? null
                          : () => setState(() => _fechaReal = null),
                ),
              ] else ...[
                const SizedBox(height: 8),
                Text(
                  'En una etapa futura solo se guarda la fecha meta. La fecha real se registra cuando la etapa sea la actual.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _notaController,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Nota',
                  hintText: 'Opcional',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed:
              etapas.isEmpty
                  ? null
                  : () => Navigator.of(context).pop(
                    _LogroFormResult(
                      etapaId: _etapaId,
                      fechaMeta: _fechaMeta,
                      fechaReal: puedeFechaReal ? _fechaReal : null,
                      nota: _notaController.text,
                    ),
                  ),
          child: const Text('Guardar'),
        ),
      ],
    );
  }

  List<LogroIndicadoresEtapa> _etapasDisponibles() {
    final logro = widget.item.logro;
    if (logro?.fechaReal != null) {
      return widget.progreso.etapas
          .where((item) => item.etapa.id == logro!.etapaId)
          .toList();
    }
    return widget.progreso.etapas.where((item) {
      return item.etapa.id == logro?.etapaId || item.asignados < item.meta;
    }).toList();
  }

  Future<void> _elegirFecha({required bool meta}) async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: (meta ? _fechaMeta : _fechaReal) ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      helpText: meta ? 'Fecha meta' : 'Fecha real',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (selected == null) return;
    setState(() {
      if (meta) {
        _fechaMeta = selected;
      } else {
        _fechaReal = selected;
      }
    });
  }
}

class _FechaField extends StatelessWidget {
  const _FechaField({
    required this.label,
    required this.value,
    required this.onPick,
    this.onClear,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onPick;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(8),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon:
              onClear == null
                  ? const Icon(Icons.calendar_today_outlined)
                  : IconButton(
                    tooltip: 'Quitar fecha',
                    onPressed: onClear,
                    icon: const Icon(Icons.close),
                  ),
        ),
        child: Text(value == null ? 'Sin fecha' : _fecha(value)),
      ),
    );
  }
}

class _LogroFormResult {
  const _LogroFormResult({
    required this.etapaId,
    this.fechaMeta,
    this.fechaReal,
    this.nota,
  });

  final String etapaId;
  final DateTime? fechaMeta;
  final DateTime? fechaReal;
  final String? nota;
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

class _EmptyLogros extends StatelessWidget {
  const _EmptyLogros();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.emoji_events_outlined, size: 56),
            SizedBox(height: 12),
            Text('Sin indicadores', style: TextStyle(fontSize: 20)),
            SizedBox(height: 6),
            Text(
              'Todavía no hay indicadores de logro cargados para esta rama.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

LogroIndicadoresEtapa? _etapaDe(
  LogrosIndicadoresProgreso progreso,
  String? etapaId,
) {
  if (etapaId == null) return null;
  for (final item in progreso.etapas) {
    if (item.etapa.id == etapaId) return item;
  }
  return null;
}

LogroIndicadoresEtapa? _etapaPorId(
  LogrosIndicadoresProgreso progreso,
  String etapaId,
) => _etapaDe(progreso, etapaId);

String _pct(double value) => '${(value * 100).round()}%';

String _fecha(DateTime? value) =>
    value == null ? 'Sin fecha' : DateFormat('dd/MM/yyyy').format(value);

String _etiquetaFiltro(_FiltroEstado filtro) {
  switch (filtro) {
    case _FiltroEstado.todos:
      return 'Todos';
    case _FiltroEstado.disponibles:
      return 'Disponibles';
    case _FiltroEstado.reservados:
      return 'Reservados';
    case _FiltroEstado.cumplidos:
      return 'Cumplidos';
  }
}
