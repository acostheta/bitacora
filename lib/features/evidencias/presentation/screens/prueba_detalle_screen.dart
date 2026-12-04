import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../data/models/evidencia_model.dart';
import '../../../../data/models/prueba_model.dart';
import '../../../../data/models/user_profile_model.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../adelanto/presentation/providers/adelanto_providers.dart';
import '../../../adelanto/presentation/providers/rama_seleccionada_provider.dart';
import '../providers/evidencia_providers.dart';
import '../widgets/media_widgets.dart';

class PruebaDetalleScreen extends ConsumerWidget {
  const PruebaDetalleScreen({super.key, required this.pruebaId});

  final String pruebaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pruebasAsync = ref.watch(pruebasRamaProvider);
    final etapas = ref.watch(etapasRamaProvider).value ?? [];

    return Scaffold(
      appBar: AppBar(title: const Text('Prueba')),
      body: pruebasAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (error, _) => Center(child: Text(AppException.from(error).message)),
        data: (pruebas) {
          PruebaModel? actual;
          for (final prueba in pruebas) {
            if (prueba.id == pruebaId) {
              actual = prueba;
              break;
            }
          }

          if (actual == null) {
            return const Center(child: Text('Prueba no encontrada.'));
          }

          final hermanas =
              pruebas
                  .where((prueba) => prueba.etapaId == actual!.etapaId)
                  .toList()
                ..sort((a, b) => a.orden.compareTo(b.orden));

          var initialIndex = hermanas.indexWhere(
            (prueba) => prueba.id == actual!.id,
          );
          if (initialIndex < 0) initialIndex = 0;

          String? etapaNombre;
          for (final etapa in etapas) {
            if (etapa.id == actual.etapaId) {
              etapaNombre = etapa.nombre;
              break;
            }
          }

          return _PruebaPager(
            pruebas: hermanas,
            initialIndex: initialIndex,
            etapaNombre: etapaNombre,
          );
        },
      ),
    );
  }
}

class _PruebaPager extends ConsumerStatefulWidget {
  const _PruebaPager({
    required this.pruebas,
    required this.initialIndex,
    required this.etapaNombre,
  });

  final List<PruebaModel> pruebas;
  final int initialIndex;
  final String? etapaNombre;

  @override
  ConsumerState<_PruebaPager> createState() => _PruebaPagerState();
}

class _PruebaPagerState extends ConsumerState<_PruebaPager> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int delta) {
    final target = _index + delta;
    if (target < 0 || target >= widget.pruebas.length) return;
    _controller.animateToPage(
      target,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: Text('Prueba ${_index + 1} de ${widget.pruebas.length}'),
        actions: [
          IconButton(
            tooltip: 'Prueba anterior',
            onPressed: _index > 0 ? () => _go(-1) : null,
            icon: const Icon(Icons.keyboard_arrow_up),
          ),
          IconButton(
            tooltip: 'Prueba siguiente',
            onPressed: _index < widget.pruebas.length - 1 ? () => _go(1) : null,
            icon: const Icon(Icons.keyboard_arrow_down),
          ),
        ],
      ),
      body: PageView.builder(
        controller: _controller,
        scrollDirection: Axis.vertical,
        itemCount: widget.pruebas.length,
        onPageChanged: (index) => setState(() => _index = index),
        itemBuilder: (context, index) {
          return _PruebaPage(
            prueba: widget.pruebas[index],
            etapaNombre: widget.etapaNombre,
            profile: profile,
          );
        },
      ),
    );
  }
}

class _PruebaPage extends ConsumerWidget {
  const _PruebaPage({
    required this.prueba,
    required this.etapaNombre,
    required this.profile,
  });

  final PruebaModel prueba;
  final String? etapaNombre;
  final UserProfileModel? profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ramaSeleccionada = ref.watch(ramaSeleccionadaProvider);
    final readOnly = profile?.rama != ramaSeleccionada;
    final evidenciasAsync =
        profile == null
            ? null
            : ref.watch(
              evidenciaPorPruebaProvider((
                jovenId: profile!.id,
                pruebaId: prueba.id,
              )),
            );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (etapaNombre != null) Chip(label: Text(etapaNombre!)),
                Chip(label: Text(prueba.tipo.label)),
                if (readOnly)
                  const Chip(
                    avatar: Icon(Icons.lock_outline, size: 18),
                    label: Text('Solo lectura'),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              prueba.grupo,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              prueba.nombre,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: () => _showDescription(context, prueba.descripcion),
              child: Text(
                prueba.descripcion,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child:
                  evidenciasAsync == null
                      ? const Card(
                        child: Center(
                          child: Text('No se encontró el perfil del joven.'),
                        ),
                      )
                      : _EvidencePanel(
                        prueba: prueba,
                        evidenciasAsync: evidenciasAsync,
                        readOnly: readOnly,
                        profileId: profile!.id,
                      ),
            ),
            const SizedBox(height: 8),
            const Card(
              child: ListTile(
                dense: true,
                leading: Icon(Icons.swipe_vertical),
                title: Text('Desliza ↑ / ↓ para cambiar de prueba'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDescription(BuildContext context, String text) {
    showDialog<void>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Descripción de la prueba'),
            content: SingleChildScrollView(child: Text(text)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cerrar'),
              ),
            ],
          ),
    );
  }
}

class _EvidencePanel extends ConsumerWidget {
  const _EvidencePanel({
    required this.prueba,
    required this.evidenciasAsync,
    required this.readOnly,
    required this.profileId,
  });

  final PruebaModel prueba;
  final AsyncValue<List<EvidenciaModel>> evidenciasAsync;
  final bool readOnly;
  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controllerState = ref.watch(evidenciaControllerProvider);

    return evidenciasAsync.when(
      loading:
          () => const Card(child: Center(child: CircularProgressIndicator())),
      error:
          (error, _) => Card(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(AppException.from(error).message),
              ),
            ),
          ),
      data: (evidencias) {
        if (evidencias.isEmpty) {
          return Card(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      readOnly
                          ? Icons.lock_outline
                          : Icons.photo_camera_outlined,
                      size: 44,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      readOnly
                          ? 'Vista de esta rama en solo lectura.\nTu perfil pertenece a otra rama.'
                          : 'Aún no has subido evidencia para esta prueba.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    if (!readOnly) ...[
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () => _openForm(context, null),
                        icon: const Icon(Icons.add_a_photo_outlined),
                        label: const Text('Subir evidencia'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }

        final descripcion = evidencias.first.descripcion;
        final primeraFecha = evidencias.first.createdAt;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.collections_outlined,
                      size: 20,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${evidencias.length} ${evidencias.length == 1 ? 'evidencia' : 'evidencias'}',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    if (primeraFecha != null)
                      Text(
                        DateFormat('dd/MM/yyyy').format(primeraFecha.toLocal()),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: () => _showDescription(context, descripcion),
                  child: Text(
                    descripcion,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: evidencias.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final evidencia = evidencias[index];
                      return SizedBox(
                        width: 140,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            EvidenceThumbnail(
                              evidencia: evidencia,
                              onTap:
                                  () => context.push(
                                    '/joven/evidencia/${evidencia.id}',
                                  ),
                            ),
                            if (!readOnly && evidencia.jovenId == profileId)
                              Positioned(
                                top: 4,
                                right: 4,
                                child: Material(
                                  color: Colors.black54,
                                  shape: const CircleBorder(),
                                  child: SizedBox(
                                    width: 30,
                                    height: 30,
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      tooltip: 'Eliminar esta evidencia',
                                      onPressed:
                                          controllerState.isLoading
                                              ? null
                                              : () => _delete(
                                                context,
                                                ref,
                                                evidencia,
                                              ),
                                      icon: const Icon(
                                        Icons.close,
                                        size: 18,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                if (!readOnly) ...[
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed:
                        controllerState.isLoading
                            ? null
                            : () => _openForm(context, descripcion),
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('Agregar más fotos'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _openForm(BuildContext context, String? descripcion) {
    final query =
        descripcion == null
            ? ''
            : '?descripcion=${Uri.encodeComponent(descripcion)}';
    context.push('/joven/prueba/${prueba.id}/evidencia$query');
  }

  void _showDescription(BuildContext context, String text) {
    showDialog<void>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Descripción de la evidencia'),
            content: SingleChildScrollView(child: Text(text)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cerrar'),
              ),
            ],
          ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    EvidenciaModel evidencia,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Eliminar evidencia'),
            content: const Text('¿Quieres eliminar este archivo?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Eliminar'),
              ),
            ],
          ),
    );

    if (confirmed != true) return;
    await ref.read(evidenciaControllerProvider.notifier).delete(evidencia);

    if (!context.mounted) return;
    final error = ref.read(evidenciaControllerProvider).error;
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppException.from(error).message)));
    }
  }
}
