import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../adelanto/presentation/providers/rama_seleccionada_provider.dart';
import '../../../adelanto/presentation/widgets/stage_insignia.dart';
import '../../domain/logros_progreso.dart';
import '../providers/logros_providers.dart';

enum _FiltroEstado { disponibles, reservados, cumplidos, todos }

class MisLogrosScreen extends ConsumerStatefulWidget {
  const MisLogrosScreen({super.key});

  @override
  ConsumerState<MisLogrosScreen> createState() => _MisLogrosScreenState();
}

class _MisLogrosScreenState extends ConsumerState<MisLogrosScreen> {
  String? _etapaSeleccionadaId;
  String? _areaSeleccionada;
  _FiltroEstado _filtroEstado = _FiltroEstado.disponibles;
  bool _vistaLista = false;
  late final PageController _constelacionController;
  bool _constelacionInicializada = false;

  @override
  void initState() {
    super.initState();
    _constelacionController = PageController();
  }

  @override
  void dispose() {
    _constelacionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).value;
    final rama = ref.watch(ramaSeleccionadaProvider);
    final progresoAsync = ref.watch(logrosProgresoProvider);
    final controllerState = ref.watch(logroControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis logros'),
        actions: [
          IconButton(
            tooltip: _vistaLista ? 'Ver mosaico' : 'Ver lista',
            onPressed: () => setState(() => _vistaLista = !_vistaLista),
            icon: Icon(
              _vistaLista ? Icons.grid_view_rounded : Icons.view_list_outlined,
            ),
          ),
        ],
      ),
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

            if (!_vistaLista) {
              if (rama == RamaScout.comunidad) {
                return _buildConstelacionComunidad(
                  context: context,
                  progreso: progreso,
                  actual: actual,
                  seleccionada: seleccionada,
                  actualIndex: actualIndex,
                  selectedIndex: selectedIndex,
                  puedeEditar: puedeEditar,
                  bloqueado: bloqueado,
                );
              }
              return _buildMosaico(
                context: context,
                progreso: progreso,
                actual: actual,
                seleccionada: seleccionada,
                actualIndex: actualIndex,
                selectedIndex: selectedIndex,
                puedeEditar: puedeEditar,
                bloqueado: bloqueado,
              );
            }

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

  Widget _buildMosaico({
    required BuildContext context,
    required LogrosIndicadoresProgreso progreso,
    required LogroIndicadoresEtapa? actual,
    required LogroIndicadoresEtapa seleccionada,
    required int actualIndex,
    required int selectedIndex,
    required bool puedeEditar,
    required bool bloqueado,
  }) {
    final esActual = seleccionada.etapa.id == actual?.etapa.id;
    final esFutura = selectedIndex > actualIndex;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _StageTrail(
          progreso: progreso,
          seleccionadaId: seleccionada.etapa.id,
          actualId: actual?.etapa.id,
          onTap: (etapaId) => setState(() => _etapaSeleccionadaId = etapaId),
        ),
        const SizedBox(height: 14),
        _MosaicoHeader(
          progreso: seleccionada,
          esActual: esActual,
          esFutura: esFutura,
        ),
        if (!puedeEditar) ...[
          const SizedBox(height: 8),
          const _NoticeCard(
            icon: Icons.lock_outline,
            message:
                'Solo lectura: tu perfil pertenece a otra rama. Puedes ver el mosaico, pero no editarlo.',
          ),
        ],
        const SizedBox(height: 14),
        _MosaicoTablero(
          progreso: seleccionada,
          puedeEditar: puedeEditar && !bloqueado,
          onEmptyTap:
              puedeEditar && !bloqueado
                  ? () => _abrirCatalogo(
                    progreso,
                    seleccionada,
                    puedeEditar: puedeEditar,
                  )
                  : null,
          onTileTap:
              puedeEditar && !bloqueado
                  ? (item) => _abrirFormulario(
                    item: item,
                    progreso: progreso,
                    etapaInicialId: item.etapaId ?? seleccionada.etapa.id,
                  )
                  : null,
        ),
        const SizedBox(height: 10),
        const _MosaicoLeyenda(),
        const SizedBox(height: 14),
        if (puedeEditar)
          FilledButton.icon(
            onPressed:
                () => _abrirCatalogo(
                  progreso,
                  seleccionada,
                  puedeEditar: puedeEditar,
                ),
            icon: const Icon(Icons.grid_view_rounded),
            label: const Text('Ver catálogo de indicadores'),
          ),
        const SizedBox(height: 12),
        Text(
          'Los indicadores son independientes de las pruebas de Adelanto Básico. Esas pruebas se trabajan en Mi ruta.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildConstelacionComunidad({
    required BuildContext context,
    required LogrosIndicadoresProgreso progreso,
    required LogroIndicadoresEtapa? actual,
    required LogroIndicadoresEtapa seleccionada,
    required int actualIndex,
    required int selectedIndex,
    required bool puedeEditar,
    required bool bloqueado,
  }) {
    if (!_constelacionInicializada) {
      _constelacionInicializada = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_constelacionController.hasClients) {
          _constelacionController.jumpToPage(selectedIndex);
        }
      });
    }
    final editable = puedeEditar && !bloqueado;
    final pendientes =
        seleccionada.indicadores.where((item) => !item.cumplido).toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _ComunidadCaminoCard(progreso: progreso, etapaActual: actual),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final pageHeight =
                constraints.maxWidth < 600
                    ? (constraints.maxWidth * 1.10).clamp(380.0, 500.0)
                    : 560.0;
            return SizedBox(
              height: pageHeight,
              child: Stack(
                children: [
                  PageView.builder(
                    controller: _constelacionController,
                    itemCount: progreso.etapas.length,
                    onPageChanged: (index) {
                      final id = progreso.etapas[index].etapa.id;
                      if (_etapaSeleccionadaId != id) {
                        setState(() => _etapaSeleccionadaId = id);
                      }
                    },
                    itemBuilder: (context, index) {
                      final etapa = progreso.etapas[index];
                      return _ComunidadConstelacionPage(
                        progreso: progreso,
                        etapa: etapa,
                        puedeEditar: editable,
                        onArea:
                            (area) => _abrirAreaComunidad(
                              progreso: progreso,
                              etapa: etapa,
                              area: area,
                              puedeEditar: editable,
                            ),
                        onCatalogo:
                            () => _abrirCatalogo(
                              progreso,
                              etapa,
                              puedeEditar: editable,
                            ),
                      );
                    },
                  ),
                  Positioned(
                    top: 4,
                    left: 4,
                    child: IconButton.filledTonal(
                      tooltip: 'Etapa anterior',
                      onPressed:
                          selectedIndex > 0
                              ? () {
                                final index = selectedIndex - 1;
                                setState(
                                  () =>
                                      _etapaSeleccionadaId =
                                          progreso.etapas[index].etapa.id,
                                );
                                if (_constelacionController.hasClients) {
                                  _constelacionController.animateToPage(
                                    index,
                                    duration: const Duration(milliseconds: 280),
                                    curve: Curves.easeOut,
                                  );
                                }
                              }
                              : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: IconButton.filledTonal(
                      tooltip: 'Etapa siguiente',
                      onPressed:
                          selectedIndex < progreso.etapas.length - 1
                              ? () {
                                final index = selectedIndex + 1;
                                setState(
                                  () =>
                                      _etapaSeleccionadaId =
                                          progreso.etapas[index].etapa.id,
                                );
                                if (_constelacionController.hasClients) {
                                  _constelacionController.animateToPage(
                                    index,
                                    duration: const Duration(milliseconds: 280),
                                    curve: Curves.easeOut,
                                  );
                                }
                              }
                              : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        if (!puedeEditar) ...[
          const SizedBox(height: 8),
          const _NoticeCard(
            icon: Icons.lock_outline,
            message:
                'Solo lectura: tu perfil pertenece a otra rama. Puedes ver la constelación, pero no editarla.',
          ),
        ] else if (selectedIndex > actualIndex) ...[
          const SizedBox(height: 8),
          const _NoticeCard(
            icon: Icons.lock_clock_outlined,
            message:
                'Etapa futura: puedes reservar indicadores con fecha meta. La fecha real se registra cuando sea la etapa actual.',
          ),
        ],
        if (selectedIndex == actualIndex &&
            seleccionada.asignados >= seleccionada.meta &&
            !seleccionada.completa) ...[
          const SizedBox(height: 8),
          _ReservadosPendientesCard(
            etapa: seleccionada,
            puedeEditar: editable,
            onMarcar:
                editable && pendientes.length == 1
                    ? () => _marcarLogrado(pendientes.first, progreso)
                    : null,
            onVerReservados:
                () => _abrirCatalogo(
                  progreso,
                  seleccionada,
                  puedeEditar: editable,
                  filtroInicial: _FiltroEstado.reservados,
                ),
          ),
        ],
        const SizedBox(height: 12),
        _RetoComunidadCard(
          etapa: seleccionada,
          esFutura: selectedIndex > actualIndex,
        ),
        if (pendientes.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Reservados en ${seleccionada.etapa.nombre}',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            pendientes.length == 1
                ? '1 indicador reservado para esta etapa.'
                : '${pendientes.length} indicadores reservados para esta etapa.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          for (final item in pendientes)
            _IndicadorTile(
              item: item,
              progreso: progreso,
              etapaActualId: actual?.etapa.id,
              puedeEditar: editable,
              onAsignar:
                  () => _abrirFormulario(
                    item: item,
                    progreso: progreso,
                    etapaInicialId: item.etapaId ?? seleccionada.etapa.id,
                  ),
              onMarcar: () => _marcarLogrado(item, progreso),
              onEditar:
                  () => _abrirFormulario(
                    item: item,
                    progreso: progreso,
                    etapaInicialId: item.etapaId ?? seleccionada.etapa.id,
                  ),
              onDesmarcar: () => _desmarcar(item),
              onQuitar: () => _quitar(item),
            ),
        ],
        const SizedBox(height: 12),
        if (editable)
          FilledButton.icon(
            onPressed:
                () => _abrirCatalogo(
                  progreso,
                  seleccionada,
                  puedeEditar: editable,
                ),
            icon: const Icon(Icons.grid_view_rounded),
            label: const Text('Ver catálogo de indicadores'),
          ),
        const SizedBox(height: 12),
        Text(
          'Toca un área para ver sus indicadores cumplidos y reservados en esta etapa.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Future<void> _abrirAreaComunidad({
    required LogrosIndicadoresProgreso progreso,
    required LogroIndicadoresEtapa etapa,
    required String area,
    required bool puedeEditar,
  }) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder:
            (_) => _AreaComunidadPage(
              etapaId: etapa.etapa.id,
              area: area,
              puedeEditar: puedeEditar,
              onEditar:
                  (item, p) => _abrirFormulario(
                    item: item,
                    progreso: p,
                    etapaInicialId: etapa.etapa.id,
                  ),
              onMarcar: _marcarLogrado,
              onDesmarcar: _desmarcar,
              onQuitar: _quitar,
              onAgregar:
                  (p) => _abrirCatalogo(
                    p,
                    etapa,
                    puedeEditar: puedeEditar,
                    areaInicial: area,
                  ),
            ),
      ),
    );
  }

  Future<void> _abrirCatalogo(
    LogrosIndicadoresProgreso progreso,
    LogroIndicadoresEtapa etapa, {
    required bool puedeEditar,
    String? areaInicial,
    _FiltroEstado filtroInicial = _FiltroEstado.disponibles,
  }) async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Cerrar catálogo',
      barrierColor: Colors.black.withValues(alpha: 0.28),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder:
          (context, animation, secondaryAnimation) => SafeArea(
            bottom: false,
            child: _CatalogoDrawer(
              etapaSeleccionadaId: etapa.etapa.id,
              areaInicial: areaInicial,
              filtroInicial: filtroInicial,
              puedeEditar: puedeEditar,
              onAsignar:
                  (item, p) => _abrirFormulario(
                    item: item,
                    progreso: p,
                    etapaInicialId: etapa.etapa.id,
                  ),
              onMarcar: _marcarLogrado,
              onEditar:
                  (item, p) => _abrirFormulario(
                    item: item,
                    progreso: p,
                    etapaInicialId: item.etapaId ?? etapa.etapa.id,
                  ),
              onDesmarcar: _desmarcar,
              onQuitar: _quitar,
            ),
          ),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return Align(
          alignment: Alignment.topCenter,
          child: FractionallySizedBox(
            heightFactor: 0.88,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, -1),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          ),
        );
      },
    );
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
                  'Asignados: ${progreso.asignados}/${progreso.meta}',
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
              '${progreso.cumplidos} de ${progreso.meta} indicadores cumplidos · ${progreso.asignados} asignados',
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
    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<String>(
            value: areaSeleccionada ?? '',
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Área de desarrollo',
              border: OutlineInputBorder(),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
            items: [
              const DropdownMenuItem(value: '', child: Text('Todas las áreas')),
              for (final area in areas)
                DropdownMenuItem(
                  value: area,
                  child: Text(area, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged:
                (value) =>
                    onArea(value == null || value.isEmpty ? null : value),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: DropdownButtonFormField<_FiltroEstado>(
            value: filtroEstado,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Estado',
              border: OutlineInputBorder(),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
            items: [
              for (final filtro in _FiltroEstado.values)
                DropdownMenuItem(
                  value: filtro,
                  child: Text(_etiquetaFiltro(filtro)),
                ),
            ],
            onChanged: (value) {
              if (value != null) onEstado(value);
            },
          ),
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
                  'Asignados: ${etapa.asignados} de ${etapa.meta}',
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

class _InsigniaProgress extends StatelessWidget {
  const _InsigniaProgress({
    required this.value,
    required this.size,
    required this.inset,
    required this.strokeWidth,
    required this.radius,
    required this.child,
  });

  final double value;
  final double size;
  final double inset;
  final double strokeWidth;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _SquareProgressPainter(
                value: value,
                trackColor: theme.colorScheme.surfaceContainerHighest,
                progressColor: theme.colorScheme.primary,
                strokeWidth: strokeWidth,
                radius: radius,
              ),
            ),
          ),
          Padding(padding: EdgeInsets.all(inset), child: child),
        ],
      ),
    );
  }
}

class _SquareProgressPainter extends CustomPainter {
  const _SquareProgressPainter({
    required this.value,
    required this.trackColor,
    required this.progressColor,
    required this.strokeWidth,
    required this.radius,
  });

  final double value;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final maxRadius = (rect.width < rect.height ? rect.width : rect.height) / 2;
    final r = radius.clamp(0.0, maxRadius);
    // Empieza en el centro superior y avanza en sentido horario.
    final path =
        Path()
          ..moveTo(rect.center.dx, rect.top)
          ..lineTo(rect.right - r, rect.top)
          ..arcToPoint(
            Offset(rect.right, rect.top + r),
            radius: Radius.circular(r),
            clockwise: true,
          )
          ..lineTo(rect.right, rect.bottom - r)
          ..arcToPoint(
            Offset(rect.right - r, rect.bottom),
            radius: Radius.circular(r),
            clockwise: true,
          )
          ..lineTo(rect.left + r, rect.bottom)
          ..arcToPoint(
            Offset(rect.left, rect.bottom - r),
            radius: Radius.circular(r),
            clockwise: true,
          )
          ..lineTo(rect.left, rect.top + r)
          ..arcToPoint(
            Offset(rect.left + r, rect.top),
            radius: Radius.circular(r),
            clockwise: true,
          )
          ..lineTo(rect.center.dx, rect.top)
          ..close();

    final trackPaint =
        Paint()
          ..color = trackColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, trackPaint);

    if (value <= 0) return;

    final progressPaint =
        Paint()
          ..color = progressColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;

    final metrics = path.computeMetrics().toList();
    final total = metrics.fold<double>(0, (sum, metric) => sum + metric.length);
    if (total <= 0) return;
    var remaining = total * value.clamp(0.0, 1.0);

    for (final metric in metrics) {
      if (remaining <= 0) break;
      final length = remaining < metric.length ? remaining : metric.length;
      canvas.drawPath(metric.extractPath(0, length), progressPaint);
      remaining -= length;
    }
  }

  @override
  bool shouldRepaint(covariant _SquareProgressPainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.radius != radius;
  }
}

class _ComunidadConstelacionPage extends StatelessWidget {
  const _ComunidadConstelacionPage({
    required this.progreso,
    required this.etapa,
    required this.puedeEditar,
    required this.onArea,
    required this.onCatalogo,
  });

  final LogrosIndicadoresProgreso progreso;
  final LogroIndicadoresEtapa etapa;
  final bool puedeEditar;
  final void Function(String area) onArea;
  final VoidCallback onCatalogo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cumplidosPorArea = <String, int>{};
    final asignadosPorArea = <String, int>{};
    for (final item in etapa.indicadores) {
      final area = item.indicador.area;
      asignadosPorArea.update(area, (value) => value + 1, ifAbsent: () => 1);
      if (item.cumplido) {
        cumplidosPorArea.update(area, (value) => value + 1, ifAbsent: () => 1);
      }
    }
    final areas = progreso.areas;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final minSide = math.min(width, height);
        final centerSize = (minSide * 0.30).clamp(108.0, 150.0);
        final bubbleSize = (minSide * 0.18).clamp(62.0, 90.0);
        final center = Offset(width / 2, height / 2);
        final radiusX = width * 0.35;
        final radiusY = height * 0.33;

        final bubbleCenters = <Offset>[];
        for (var i = 0; i < areas.length; i++) {
          final angle = -math.pi / 2 + i * math.pi / 3;
          bubbleCenters.add(
            Offset(
              center.dx + math.cos(angle) * radiusX,
              center.dy + math.sin(angle) * radiusY,
            ),
          );
        }

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _ConstelacionLinesPainter(
                  center: center,
                  bubbles: bubbleCenters,
                  color: theme.colorScheme.outlineVariant,
                ),
              ),
            ),
            Positioned(
              left: center.dx - centerSize / 2,
              top: center.dy - centerSize / 2,
              child: Semantics(
                button: true,
                label:
                    '${etapa.etapa.nombre}. '
                    '${etapa.cumplidos} de ${etapa.meta} indicadores cumplidos.',
                child: GestureDetector(
                  onTap: onCatalogo,
                  child: _InsigniaProgress(
                    value: etapa.porcentaje,
                    size: centerSize,
                    inset: centerSize * 0.12,
                    strokeWidth: 7,
                    radius: centerSize * 0.22,
                    child: StageInsignia(
                      etapa: etapa.etapa,
                      size: centerSize * 0.72,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: center.dx - 45,
              top: center.dy + centerSize / 2 + 4,
              child: _CenterProgressPill(progreso: etapa),
            ),
            for (var i = 0; i < areas.length; i++)
              Positioned(
                left: bubbleCenters[i].dx - (bubbleSize + 18) / 2,
                top: bubbleCenters[i].dy - bubbleSize / 2,
                child: _AreaBubble(
                  area: areas[i],
                  cumplidos: cumplidosPorArea[areas[i]] ?? 0,
                  asignados: asignadosPorArea[areas[i]] ?? 0,
                  size: bubbleSize,
                  onTap: () => onArea(areas[i]),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CenterProgressPill extends StatelessWidget {
  const _CenterProgressPill({required this.progreso});

  final LogroIndicadoresEtapa progreso;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 90,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '${progreso.cumplidos}/${progreso.meta}',
        textAlign: TextAlign.center,
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _AreaBubble extends StatelessWidget {
  const _AreaBubble({
    required this.area,
    required this.cumplidos,
    required this.asignados,
    required this.size,
    required this.onTap,
  });

  final String area;
  final int cumplidos;
  final int asignados;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _areaColor(area);
    final tieneAsignados = asignados > 0;
    final reservados = (asignados - cumplidos).clamp(0, asignados);

    return Semantics(
      button: true,
      label:
          '$area. $cumplidos ${cumplidos == 1 ? 'cumplido' : 'cumplidos'} y '
          '$reservados ${reservados == 1 ? 'reservado' : 'reservados'} en esta etapa.',
      child: SizedBox(
        width: size + 18,
        child: Column(
          children: [
            SizedBox(
              width: size,
              height: size,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  customBorder: const CircleBorder(),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(
                        alpha: tieneAsignados ? 0.16 : 0.07,
                      ),
                      border: Border.all(
                        color: color.withValues(
                          alpha: tieneAsignados ? 0.65 : 0.22,
                        ),
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          tieneAsignados ? _areaIcon(area) : Icons.add,
                          color:
                              tieneAsignados
                                  ? color
                                  : color.withValues(alpha: 0.55),
                          size: size * 0.28,
                        ),
                        if (tieneAsignados) ...[
                          const SizedBox(height: 1),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '$cumplidos',
                                  style: TextStyle(
                                    fontSize: size * 0.17,
                                    fontWeight: FontWeight.w800,
                                    color: color,
                                  ),
                                ),
                                TextSpan(
                                  text: '/$asignados',
                                  style: TextStyle(
                                    fontSize: size * 0.12,
                                    fontWeight: FontWeight.w700,
                                    color: color.withValues(alpha: 0.8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              area,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                height: 1.1,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConstelacionLinesPainter extends CustomPainter {
  const _ConstelacionLinesPainter({
    required this.center,
    required this.bubbles,
    required this.color,
  });

  final Offset center;
  final List<Offset> bubbles;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = color.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..strokeCap = StrokeCap.round;

    for (final bubble in bubbles) {
      final delta = bubble - center;
      final length = delta.distance;
      if (length <= 0) continue;
      final direction = delta / length;
      var distance = 0.0;
      while (distance < length) {
        final end = math.min(distance + 5, length);
        canvas.drawLine(
          center + direction * distance,
          center + direction * end,
          paint,
        );
        distance += 9;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ConstelacionLinesPainter oldDelegate) {
    return oldDelegate.center != center ||
        oldDelegate.color != color ||
        oldDelegate.bubbles != bubbles;
  }
}

class _ReservadosPendientesCard extends StatelessWidget {
  const _ReservadosPendientesCard({
    required this.etapa,
    required this.puedeEditar,
    required this.onVerReservados,
    this.onMarcar,
  });

  final LogroIndicadoresEtapa etapa;
  final bool puedeEditar;
  final VoidCallback onVerReservados;
  final VoidCallback? onMarcar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pendientes =
        etapa.indicadores.where((item) => !item.cumplido).toList();
    if (pendientes.isEmpty) return const SizedBox.shrink();
    final areas =
        <String>{for (final item in pendientes) item.indicador.area}.toList();
    final texto =
        pendientes.length == 1
            ? 'Te falta cumplir 1 indicador reservado para completar '
                '${etapa.etapa.nombre}.'
            : 'Te faltan cumplir ${pendientes.length} indicadores reservados '
                'para completar ${etapa.etapa.nombre}.';

    return Card(
      color: theme.colorScheme.tertiaryContainer.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.event_available_outlined,
                  color: theme.colorScheme.tertiary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        texto,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        pendientes.length == 1
                            ? 'Ya está reservado en ${areas.join(', ')}. '
                                'Márcalo como cumplido cuando lo termines.'
                            : 'Ya están reservados en ${areas.join(', ')}. '
                                'Márcalos como cumplidos cuando los termines.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (puedeEditar)
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 4,
                children: [
                  if (onMarcar != null)
                    FilledButton.icon(
                      onPressed: onMarcar,
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('Marcar cumplido'),
                    ),
                  TextButton(
                    onPressed: onVerReservados,
                    child: const Text('Ver reservados'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _RetoComunidadCard extends StatelessWidget {
  const _RetoComunidadCard({required this.etapa, this.esFutura = false});

  final LogroIndicadoresEtapa etapa;
  final bool esFutura;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.primaryContainer,
              ),
              child: Icon(
                Icons.flag_outlined,
                color: theme.colorScheme.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reto de ${etapa.etapa.nombre}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${etapa.meta}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        TextSpan(
                          text: ' indicadores para completar la etapa.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    esFutura
                        ? 'Se desbloquea al completar la etapa anterior. '
                            'Mientras tanto puedes ir eligiendo indicadores.'
                        : 'Tú eliges cómo: puedes combinarlos de cualquier '
                            'área. Las áreas no tienen cuota.',
                    style: theme.textTheme.bodySmall,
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

class _ComunidadCaminoCard extends StatelessWidget {
  const _ComunidadCaminoCard({
    required this.progreso,
    required this.etapaActual,
  });

  final LogrosIndicadoresProgreso progreso;
  final LogroIndicadoresEtapa? etapaActual;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxima = progreso.etapaMaxima;
    final porcentaje = progreso.porcentajeCamino;
    final nombreMeta = maxima?.etapa.nombre ?? 'la máxima insignia';

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (maxima != null)
                  Semantics(
                    label: 'Máxima insignia: ${maxima.etapa.nombre}',
                    child: StageInsignia(etapa: maxima.etapa, size: 76),
                  )
                else
                  Icon(
                    Icons.route_outlined,
                    size: 52,
                    color: theme.colorScheme.primary,
                  ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Progreso hacia $nombreMeta',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        etapaActual == null
                            ? 'Etapa actual: sin etapa'
                            : 'Etapa actual: ${etapaActual!.etapa.nombre}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: porcentaje,
                      minHeight: 9,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  _pct(porcentaje),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StageTrail extends StatefulWidget {
  const _StageTrail({
    required this.progreso,
    required this.seleccionadaId,
    required this.actualId,
    required this.onTap,
  });

  final LogrosIndicadoresProgreso progreso;
  final String seleccionadaId;
  final String? actualId;
  final ValueChanged<String> onTap;

  @override
  State<_StageTrail> createState() => _StageTrailState();
}

class _StageTrailState extends State<_StageTrail> {
  static const _nodeWidth = 124.0;
  static const _separatorWidth = 22.0;

  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _centrarSeleccionada());
  }

  @override
  void didUpdateWidget(covariant _StageTrail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seleccionadaId != widget.seleccionadaId) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _centrarSeleccionada(),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _centrarSeleccionada() {
    if (!mounted || !_controller.hasClients) return;
    final index = widget.progreso.etapas.indexWhere(
      (item) => item.etapa.id == widget.seleccionadaId,
    );
    if (index < 0) return;
    final position = _controller.position;
    final target =
        (index * (_nodeWidth + _separatorWidth)) -
        (position.viewportDimension - _nodeWidth) / 2;
    final clamped = target.clamp(0.0, position.maxScrollExtent);
    if ((position.pixels - clamped).abs() < 1) return;
    _controller.animateTo(
      clamped,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 144,
      child: ListView.separated(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        itemCount: widget.progreso.etapas.length,
        separatorBuilder:
            (_, __) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Icon(
                Icons.chevron_right,
                size: 18,
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
        itemBuilder: (context, index) {
          final item = widget.progreso.etapas[index];
          return _StageTrailNode(
            progreso: item,
            seleccionada: item.etapa.id == widget.seleccionadaId,
            actual: item.etapa.id == widget.actualId,
            onTap: () => widget.onTap(item.etapa.id),
          );
        },
      ),
    );
  }
}

class _StageTrailNode extends StatelessWidget {
  const _StageTrailNode({
    required this.progreso,
    required this.seleccionada,
    required this.actual,
    required this.onTap,
  });

  final LogroIndicadoresEtapa progreso;
  final bool seleccionada;
  final bool actual;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 124,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color:
                seleccionada
                    ? theme.colorScheme.primaryContainer.withValues(alpha: 0.45)
                    : null,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color:
                  seleccionada
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outlineVariant,
              width: seleccionada ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  _InsigniaProgress(
                    value: progreso.porcentaje,
                    size: 62,
                    inset: 7,
                    strokeWidth: 5,
                    radius: 16,
                    child: StageInsignia(etapa: progreso.etapa, size: 48),
                  ),
                  if (progreso.completa)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Icon(
                        Icons.check_circle,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                progreso.etapa.nombre,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${progreso.cumplidos}/${progreso.meta}',
                style: theme.textTheme.bodySmall,
              ),
              if (actual)
                Text(
                  'Actual',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MosaicoHeader extends StatelessWidget {
  const _MosaicoHeader({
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
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _InsigniaProgress(
              value: progreso.porcentaje,
              size: 90,
              inset: 9,
              strokeWidth: 7,
              radius: 20,
              child: StageInsignia(etapa: progreso.etapa, size: 72),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    progreso.etapa.nombre,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${progreso.cumplidos} de ${progreso.meta} indicadores cumplidos',
                    style: theme.textTheme.bodyMedium,
                  ),
                  Text(
                    'Asignados: ${progreso.asignados}/${progreso.meta} · ${_pct(progreso.porcentaje)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (progreso.completa)
                        Chip(
                          visualDensity: VisualDensity.compact,
                          avatar: const Icon(Icons.check_circle, size: 16),
                          label: const Text('Completada'),
                        ),
                      if (esActual && !progreso.completa)
                        Chip(
                          visualDensity: VisualDensity.compact,
                          avatar: const Icon(Icons.play_arrow, size: 16),
                          label: const Text('Etapa actual'),
                        ),
                      if (esFutura)
                        Chip(
                          visualDensity: VisualDensity.compact,
                          avatar: const Icon(
                            Icons.lock_clock_outlined,
                            size: 16,
                          ),
                          label: const Text('Etapa futura'),
                        ),
                    ],
                  ),
                  if (esActual && !progreso.completa)
                    Text(
                      'Puedes reservar y marcar indicadores como cumplidos.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  if (esFutura)
                    Text(
                      'Solo reservas con fecha meta. La fecha real se registra cuando sea la etapa actual.',
                      style: theme.textTheme.bodySmall,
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

class _MosaicoTablero extends StatelessWidget {
  const _MosaicoTablero({
    required this.progreso,
    required this.puedeEditar,
    this.onEmptyTap,
    this.onTileTap,
  });

  final LogroIndicadoresEtapa progreso;
  final bool puedeEditar;
  final VoidCallback? onEmptyTap;
  final void Function(IndicadorEstado item)? onTileTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vacios = (progreso.meta - progreso.asignados).clamp(0, progreso.meta);

    return LayoutBuilder(
      builder: (context, constraints) {
        final tileSize = constraints.maxWidth < 430 ? 50.0 : 62.0;
        return ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.35,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Stack(
              children: [
                if (progreso.etapa.insigniaAsset != null)
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0.05 + (0.14 * progreso.porcentaje),
                      child: Image.asset(
                        progreso.etapa.insigniaAsset!,
                        fit: BoxFit.contain,
                      ),
                    ),
                  )
                else
                  Positioned.fill(
                    child: Center(
                      child: Icon(
                        Icons.explore_outlined,
                        size: 180,
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.05,
                        ),
                      ),
                    ),
                  ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final item in progreso.indicadores)
                      _MosaicoTile(
                        item: item,
                        size: tileSize,
                        onTap:
                            puedeEditar && onTileTap != null
                                ? () => onTileTap!(item)
                                : null,
                      ),
                    for (var i = 0; i < vacios; i++)
                      _MosaicoTile.empty(
                        size: tileSize,
                        onTap: puedeEditar ? onEmptyTap : null,
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MosaicoTile extends StatelessWidget {
  const _MosaicoTile({required this.item, required this.size, this.onTap});

  const _MosaicoTile.empty({required this.size, this.onTap}) : item = null;

  final IndicadorEstado? item;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = item;

    if (data == null) {
      return Semantics(
        button: onTap != null,
        label: 'Espacio por llenar',
        child: Tooltip(
          message: 'Espacio por llenar',
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: _DashedBorder(
              color: theme.colorScheme.outlineVariant,
              radius: 12,
              child: SizedBox(
                width: size,
                height: size,
                child: Center(
                  child: Icon(
                    Icons.add,
                    size: size * 0.28,
                    color: theme.colorScheme.outline.withValues(alpha: 0.55),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final color = _areaColor(data.indicador.area);
    final completado = data.cumplido;
    final foreground = completado ? Colors.white : color;
    final fondo = completado ? color : color.withValues(alpha: 0.13);

    final contenido = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          Center(
            child: Icon(
              _areaIcon(data.indicador.area),
              size: size * 0.34,
              color: foreground,
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: Icon(
              completado ? Icons.check_circle : Icons.event_outlined,
              size: 14,
              color: foreground,
            ),
          ),
        ],
      ),
    );

    final label =
        '${data.indicador.area}. ${data.indicador.descripcion}. '
        '${completado ? 'Cumplido' : 'Reservado'}';

    return Semantics(
      button: onTap != null,
      label: label,
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child:
              completado
                  ? contenido
                  : _DashedBorder(color: color, radius: 12, child: contenido),
        ),
      ),
    );
  }
}

class _DashedBorder extends StatelessWidget {
  const _DashedBorder({
    required this.color,
    required this.radius,
    required this.child,
  });

  final Color color;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(color: color, radius: radius),
      child: child,
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
    final path =
        Path()..addRRect(
          RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
        );

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + 6).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + 4;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}

class _MosaicoLeyenda extends StatelessWidget {
  const _MosaicoLeyenda();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        _LeyendaItem(
          color: theme.colorScheme.primary,
          icon: Icons.check_circle,
          label: 'Cumplido',
        ),
        _LeyendaItem(
          color: const Color(0xFFE9A23B),
          icon: Icons.event_outlined,
          label: 'Reservado',
        ),
        _LeyendaItem(
          color: theme.colorScheme.outline,
          icon: Icons.add,
          label: 'Vacío',
        ),
      ],
    );
  }
}

class _LeyendaItem extends StatelessWidget {
  const _LeyendaItem({
    required this.color,
    required this.icon,
    required this.label,
  });

  final Color color;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _AreaComunidadPage extends ConsumerWidget {
  const _AreaComunidadPage({
    required this.etapaId,
    required this.area,
    required this.puedeEditar,
    required this.onEditar,
    required this.onMarcar,
    required this.onDesmarcar,
    required this.onQuitar,
    required this.onAgregar,
  });

  final String etapaId;
  final String area;
  final bool puedeEditar;
  final void Function(IndicadorEstado item, LogrosIndicadoresProgreso progreso)
  onEditar;
  final void Function(IndicadorEstado item, LogrosIndicadoresProgreso progreso)
  onMarcar;
  final void Function(IndicadorEstado item) onDesmarcar;
  final void Function(IndicadorEstado item) onQuitar;
  final void Function(LogrosIndicadoresProgreso progreso) onAgregar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final color = _areaColor(area);
    final progresoAsync = ref.watch(logrosProgresoProvider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(_areaIcon(area), color: color, size: 22),
            const SizedBox(width: 8),
            Flexible(child: Text(area, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
      body: progresoAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (error, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(AppException.from(error).message),
              ),
            ),
        data: (progreso) {
          final etapa = _etapaDe(progreso, etapaId) ?? progreso.etapaActual;
          if (etapa == null) return const SizedBox.shrink();

          final asignados =
              etapa.indicadores
                  .where((item) => item.indicador.area == area)
                  .toList();
          final cumplidos = asignados.where((item) => item.cumplido).toList();
          final reservados = asignados.length - cumplidos.length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: color.withValues(alpha: 0.14),
                        ),
                        child: Icon(
                          Icons.flag_outlined,
                          color: color,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Reto de ${etapa.etapa.nombre}',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${etapa.meta} indicadores para completar la etapa. '
                              'Tú eliges cómo: puedes combinarlos de cualquier área.',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Tu avance en $area',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${cumplidos.length} '
                '${cumplidos.length == 1 ? 'cumplido' : 'cumplidos'} · '
                '$reservados ${reservados == 1 ? 'reservado' : 'reservados'} '
                'en ${etapa.etapa.nombre}',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              if (asignados.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        Icon(
                          _areaIcon(area),
                          size: 34,
                          color: color.withValues(alpha: 0.7),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Aún no has elegido indicadores de $area para '
                          '${etapa.etapa.nombre}.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Las metas son desafíos: puedes empezar por el área '
                          'que quieras.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        if (puedeEditar)
                          FilledButton.tonalIcon(
                            onPressed: () => onAgregar(progreso),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Ver indicadores del área'),
                          ),
                      ],
                    ),
                  ),
                )
              else ...[
                LayoutBuilder(
                  builder: (context, constraints) {
                    final size = ((constraints.maxWidth - 30) / 4).clamp(
                      54.0,
                      84.0,
                    );
                    return Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final item in asignados)
                          _MosaicoTile(
                            item: item,
                            size: size,
                            onTap:
                                puedeEditar
                                    ? () => onEditar(item, progreso)
                                    : null,
                          ),
                        if (puedeEditar)
                          _MosaicoTile.empty(
                            size: size,
                            onTap: () => onAgregar(progreso),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 10),
                const _MosaicoLeyenda(),
                const SizedBox(height: 18),
                Text(
                  'Indicadores de esta etapa',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                for (final item in asignados)
                  _IndicadorTile(
                    item: item,
                    progreso: progreso,
                    etapaActualId: progreso.etapaActual?.etapa.id,
                    puedeEditar: puedeEditar,
                    onAsignar: () => onEditar(item, progreso),
                    onMarcar: () => onMarcar(item, progreso),
                    onEditar: () => onEditar(item, progreso),
                    onDesmarcar: () => onDesmarcar(item),
                    onQuitar: () => onQuitar(item),
                  ),
              ],
              if (puedeEditar && asignados.isNotEmpty) ...[
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () => onAgregar(progreso),
                  icon: const Icon(Icons.grid_view_rounded),
                  label: Text('Ver catálogo de $area'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _CatalogoDrawer extends ConsumerStatefulWidget {
  const _CatalogoDrawer({
    required this.etapaSeleccionadaId,
    required this.puedeEditar,
    this.areaInicial,
    this.filtroInicial = _FiltroEstado.disponibles,
    required this.onAsignar,
    required this.onMarcar,
    required this.onEditar,
    required this.onDesmarcar,
    required this.onQuitar,
  });

  final String etapaSeleccionadaId;
  final String? areaInicial;
  final _FiltroEstado filtroInicial;
  final bool puedeEditar;
  final void Function(IndicadorEstado item, LogrosIndicadoresProgreso progreso)
  onAsignar;
  final void Function(IndicadorEstado item, LogrosIndicadoresProgreso progreso)
  onMarcar;
  final void Function(IndicadorEstado item, LogrosIndicadoresProgreso progreso)
  onEditar;
  final void Function(IndicadorEstado item) onDesmarcar;
  final void Function(IndicadorEstado item) onQuitar;

  @override
  ConsumerState<_CatalogoDrawer> createState() => _CatalogoDrawerState();
}

class _CatalogoDrawerState extends ConsumerState<_CatalogoDrawer> {
  String? _area;
  late _FiltroEstado _filtro;

  @override
  void initState() {
    super.initState();
    _area = widget.areaInicial;
    _filtro = widget.filtroInicial;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progresoAsync = ref.watch(logrosProgresoProvider);

    return progresoAsync.when(
      loading:
          () => _shell(theme, const Center(child: CircularProgressIndicator())),
      error:
          (error, _) => _shell(
            theme,
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(AppException.from(error).message),
              ),
            ),
          ),
      data: (progreso) {
        if (progreso.etapas.isEmpty) {
          return const SizedBox.shrink();
        }
        final etapa =
            _etapaDe(progreso, widget.etapaSeleccionadaId) ??
            progreso.etapaActual ??
            progreso.etapas.first;

        final visibles =
            progreso.catalogo.where((item) {
              if (_area != null && item.indicador.area != _area) return false;
              switch (_filtro) {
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

        return _shell(
          theme,
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 8, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Registrar indicadores',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${etapa.etapa.nombre} · ${etapa.asignados}/${etapa.meta} asignados',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Las metas son desafíos: elige los indicadores '
                            'que quieras para completarlas.',
                            style: theme.textTheme.bodySmall,
                          ),
                          if (!widget.puedeEditar)
                            Text(
                              'Solo lectura',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _Filtros(
                  areas: progreso.areas,
                  areaSeleccionada: _area,
                  filtroEstado: _filtro,
                  onArea: (value) => setState(() => _area = value),
                  onEstado: (value) => setState(() => _filtro = value),
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: visibles.length,
                  itemBuilder: (context, index) {
                    final item = visibles[index];
                    return _IndicadorTile(
                      item: item,
                      progreso: progreso,
                      etapaActualId: progreso.etapaActual?.etapa.id,
                      puedeEditar: widget.puedeEditar,
                      onAsignar: () => widget.onAsignar(item, progreso),
                      onMarcar: () => widget.onMarcar(item, progreso),
                      onEditar: () => widget.onEditar(item, progreso),
                      onDesmarcar: () => widget.onDesmarcar(item),
                      onQuitar: () => widget.onQuitar(item),
                    );
                  },
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Widget _shell(ThemeData theme, Widget child) {
    return Material(
      color: theme.colorScheme.surface,
      elevation: 12,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: child,
    );
  }
}

Color _areaColor(String area) {
  switch (area) {
    case 'Corporalidad':
      return const Color(0xFFE9A23B);
    case 'Creatividad':
      return const Color(0xFF9B59B6);
    case 'Carácter':
      return const Color(0xFF4F86F7);
    case 'Afectividad':
      return const Color(0xFFE85D75);
    case 'Sociabilidad':
      return const Color(0xFF2E9E5B);
    case 'Espiritualidad':
      return const Color(0xFF2A9D8F);
    default:
      return const Color(0xFF6B7280);
  }
}

IconData _areaIcon(String area) {
  switch (area) {
    case 'Corporalidad':
      return Icons.fitness_center;
    case 'Creatividad':
      return Icons.palette_outlined;
    case 'Carácter':
      return Icons.shield_outlined;
    case 'Afectividad':
      return Icons.favorite_border;
    case 'Sociabilidad':
      return Icons.groups_outlined;
    case 'Espiritualidad':
      return Icons.self_improvement;
    default:
      return Icons.emoji_events_outlined;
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
