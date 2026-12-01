import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../data/models/etapa_model.dart';
import '../../../../data/models/evidencia_model.dart';
import '../../../../data/models/prueba_model.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../adelanto/presentation/providers/adelanto_providers.dart';
import '../providers/evidencia_providers.dart';
import '../widgets/media_widgets.dart';

class PruebaDetalleScreen extends ConsumerStatefulWidget {
  const PruebaDetalleScreen({super.key, required this.pruebaId});

  final String pruebaId;

  @override
  ConsumerState<PruebaDetalleScreen> createState() =>
      _PruebaDetalleScreenState();
}

class _PruebaDetalleScreenState extends ConsumerState<PruebaDetalleScreen> {
  bool _navigating = false;

  List<PruebaModel> _hermanas(PruebaModel prueba) {
    final todas = ref.read(pruebasTropaProvider).value ?? [];
    return todas.where((item) => item.etapaId == prueba.etapaId).toList()
      ..sort((a, b) => a.orden.compareTo(b.orden));
  }

  bool _canGo(PruebaModel prueba, int delta) {
    final hermanas = _hermanas(prueba);
    final index = hermanas.indexWhere((item) => item.id == prueba.id);
    if (index < 0) return false;
    final target = index + delta;
    return target >= 0 && target < hermanas.length;
  }

  void _go(PruebaModel prueba, int delta) {
    if (_navigating) return;

    final hermanas = _hermanas(prueba);
    final index = hermanas.indexWhere((item) => item.id == prueba.id);
    if (index < 0) return;

    final target = index + delta;
    if (target < 0 || target >= hermanas.length) {
      _navigating = true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            delta > 0
                ? 'No hay más pruebas en esta etapa.'
                : 'No hay pruebas anteriores en esta etapa.',
          ),
        ),
      );
      Future<void>.delayed(const Duration(milliseconds: 900), () {
        if (mounted) _navigating = false;
      });
      return;
    }

    _navigating = true;
    context.replace('/joven/prueba/${hermanas[target].id}');
  }

  @override
  Widget build(BuildContext context) {
    final pruebaAsync = ref.watch(pruebaByIdProvider(widget.pruebaId));
    final etapas = ref.watch(etapasTropaProvider).value ?? [];
    final profile = ref.watch(currentProfileProvider).value;
    final pruebaActual = pruebaAsync.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Prueba'),
        actions: [
          if (pruebaActual != null)
            IconButton(
              tooltip: 'Prueba anterior',
              onPressed:
                  _canGo(pruebaActual, -1) ? () => _go(pruebaActual, -1) : null,
              icon: const Icon(Icons.keyboard_arrow_up),
            ),
          if (pruebaActual != null)
            IconButton(
              tooltip: 'Prueba siguiente',
              onPressed:
                  _canGo(pruebaActual, 1) ? () => _go(pruebaActual, 1) : null,
              icon: const Icon(Icons.keyboard_arrow_down),
            ),
        ],
      ),
      body: pruebaAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (error, _) => Center(child: Text(AppException.from(error).message)),
        data: (prueba) {
          if (prueba == null) {
            return const Center(child: Text('Prueba no encontrada.'));
          }

          EtapaModel? etapa;
          for (final item in etapas) {
            if (item.id == prueba.etapaId) {
              etapa = item;
              break;
            }
          }

          final evidenciasAsync =
              profile == null
                  ? null
                  : ref.watch(
                    evidenciaPorPruebaProvider((
                      jovenId: profile.id,
                      pruebaId: prueba.id,
                    )),
                  );

          return NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification is OverscrollNotification) {
                if (notification.overscroll > 8) {
                  _go(prueba, 1);
                } else if (notification.overscroll < -8) {
                  _go(prueba, -1);
                }
              }
              return false;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
              padding: const EdgeInsets.all(20),
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (etapa != null) Chip(label: Text(etapa.nombre)),
                    Chip(label: Text(prueba.tipo.label)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  prueba.grupo,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.verde,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  prueba.nombre,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  prueba.descripcion,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 24),
                if (evidenciasAsync == null)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No se encontró el perfil del joven.'),
                    ),
                  )
                else
                  _EvidenceSection(
                    prueba: prueba,
                    evidenciasAsync: evidenciasAsync,
                  ),
                if (_hermanas(prueba).length > 1) ...[
                  const SizedBox(height: 8),
                  const Card(
                    child: ListTile(
                      leading: Icon(Icons.swipe_vertical),
                      title: Text('Desliza para cambiar de prueba'),
                      subtitle: Text(
                        'Hacia arriba: siguiente. Hacia abajo: anterior.',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EvidenceSection extends ConsumerWidget {
  const _EvidenceSection({required this.prueba, required this.evidenciasAsync});

  final PruebaModel prueba;
  final AsyncValue<List<EvidenciaModel>> evidenciasAsync;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controllerState = ref.watch(evidenciaControllerProvider);

    return evidenciasAsync.when(
      loading:
          () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
      error:
          (error, _) => Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(AppException.from(error).message),
            ),
          ),
      data: (evidencias) {
        if (evidencias.isEmpty) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    Icons.photo_camera_outlined,
                    size: 44,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Aún no has subido evidencia para esta prueba.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _openForm(context, null),
                    icon: const Icon(Icons.add_a_photo_outlined),
                    label: const Text('Subir evidencia'),
                  ),
                ],
              ),
            ),
          );
        }

        final descripcion = evidencias.first.descripcion;
        final primeraFecha = evidencias.first.createdAt;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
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
                const SizedBox(height: 10),
                Text(
                  descripcion,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: evidencias.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1,
                  ),
                  itemBuilder: (context, index) {
                    final evidencia = evidencias[index];
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        EvidenceThumbnail(
                          evidencia: evidencia,
                          onTap:
                              () => context.push(
                                '/joven/evidencia/${evidencia.id}',
                              ),
                        ),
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
                                        : () =>
                                            _delete(context, ref, evidencia),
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
                    );
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    FilledButton.icon(
                      onPressed:
                          controllerState.isLoading
                              ? null
                              : () => _openForm(context, descripcion),
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: const Text('Agregar más fotos'),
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

  void _openForm(BuildContext context, String? descripcion) {
    final query =
        descripcion == null
            ? ''
            : '?descripcion=${Uri.encodeComponent(descripcion)}';
    context.push('/joven/prueba/${prueba.id}/evidencia$query');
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
