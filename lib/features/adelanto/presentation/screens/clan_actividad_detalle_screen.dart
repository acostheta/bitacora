import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../data/models/clan_actividad_model.dart';
import '../../../../data/models/clan_actividad_personal_model.dart';
import '../../../../data/models/clan_meta_model.dart';
import '../../../../data/models/etapa_model.dart';
import '../../../../data/models/evidencia_model.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../evidencias/presentation/widgets/media_widgets.dart';
import '../../../logros/presentation/providers/logros_providers.dart';
import '../providers/adelanto_providers.dart';
import '../providers/clan_providers.dart';

class ClanActividadDetalleScreen extends ConsumerWidget {
  const ClanActividadDetalleScreen({
    super.key,
    required this.etapaId,
    this.actividadId,
    this.personalId,
  }) : assert(
         (actividadId != null) ^ (personalId != null),
         'Indicá una actividad compartida o una personal.',
       );

  final String etapaId;
  final String? actividadId;
  final String? personalId;

  bool get esPersonal => personalId != null;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final evidenciasAsync = ref.watch(clanEvidenciasJovenProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(esPersonal ? 'Actividad personal' : 'Actividad de Clan'),
      ),
      body: evidenciasAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (error, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(AppException.from(error).message),
              ),
            ),
        data: (evidencias) {
          final etapas = ref.watch(clanEtapasProvider).value ?? [];
          final actividades = ref.watch(clanActividadesProvider).value ?? [];
          final personales = ref.watch(clanPersonalesJovenProvider).value ?? [];
          final metas = ref.watch(clanMetasJovenProvider).value ?? [];
          final profile = ref.watch(currentProfileProvider).value;

          EtapaModel? etapa;
          for (final item in etapas) {
            if (item.id == etapaId) {
              etapa = item;
              break;
            }
          }

          ClanActividadModel? actividad;
          for (final item in actividades) {
            if (item.id == actividadId) {
              actividad = item;
              break;
            }
          }

          ClanActividadPersonalModel? personal;
          for (final item in personales) {
            if (item.id == personalId) {
              personal = item;
              break;
            }
          }

          if (etapa == null ||
              (esPersonal ? personal == null : actividad == null)) {
            return const Center(child: Text('No se encontró la actividad.'));
          }

          final puedeEditar =
              profile?.rol == RolUsuario.joven &&
              profile?.rama == RamaScout.clan;

          final evidenciasActividad =
              evidencias
                  .where(
                    (evidencia) =>
                        evidencia.clanEtapaId == etapaId &&
                        (esPersonal
                            ? evidencia.clanPersonalId == personalId
                            : evidencia.clanActividadId == actividadId),
                  )
                  .toList();

          ClanMetaModel? meta;
          for (final item in metas) {
            if (item.etapaId != etapaId) continue;
            if (esPersonal
                ? item.personalId == personalId
                : item.actividadId == actividadId) {
              meta = item;
              break;
            }
          }

          final fechaEvidencia =
              evidenciasActividad.isEmpty
                  ? null
                  : evidenciasActividad.first.createdAt;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Chip(label: Text(etapa.nombre)),
                  Chip(
                    label: Text(
                      esPersonal ? 'Personal' : actividad!.tipo.label,
                    ),
                  ),
                  if (!puedeEditar)
                    const Chip(
                      avatar: Icon(Icons.lock_outline, size: 18),
                      label: Text('Solo lectura'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (!esPersonal) ...[
                Text(
                  actividad!.area,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  actividad.subarea,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 4),
              ],
              Text(
                esPersonal ? personal!.nombre : actividad!.nombre,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                esPersonal ? personal!.descripcion : actividad!.descripcion,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              if (profile != null)
                _MetaClanCard(
                  meta: meta,
                  jovenId: profile.id,
                  etapaId: etapaId,
                  actividadId: actividadId,
                  personalId: personalId,
                  puedeEditar: puedeEditar,
                  pruebas: evidenciasActividad.length,
                  fechaEvidencia: fechaEvidencia,
                ),
              const SizedBox(height: 16),
              if (evidenciasActividad.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(
                          puedeEditar
                              ? Icons.photo_camera_outlined
                              : Icons.lock_outline,
                          size: 44,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          puedeEditar
                              ? 'Aún no has subido evidencia para esta actividad.'
                              : 'Vista de esta rama en solo lectura.\nTu perfil pertenece a otra rama.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (puedeEditar) ...[
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: () => _openForm(context),
                            icon: const Icon(Icons.add_a_photo_outlined),
                            label: const Text('Subir evidencia'),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              else
                _EvidenciasPanel(
                  evidencias: evidenciasActividad,
                  puedeEditar: puedeEditar,
                  jovenId: profile?.id,
                  onAgregar: () => _openForm(context),
                  onEliminar: (evidencia) => _delete(context, ref, evidencia),
                  onAbrir:
                      (evidencia) =>
                          context.push('/joven/evidencia/${evidencia.id}'),
                ),
              const SizedBox(height: 16),
              Text(
                esPersonal
                    ? 'Esta actividad cuenta para la cuota de personales de la etapa.'
                    : 'Esta actividad cuenta para la cuota de ${actividad!.tipo.label.toLowerCase()}s de la etapa.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }

  void _openForm(BuildContext context) {
    final base =
        esPersonal
            ? '/joven/clan/$etapaId/personal/$personalId'
            : '/joven/clan/$etapaId/actividad/$actividadId';
    context.push('$base/evidencia');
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
    await ref.read(clanEvidenciaControllerProvider.notifier).delete(evidencia);

    if (!context.mounted) return;
    final error = ref.read(clanEvidenciaControllerProvider).error;
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppException.from(error).message)));
    }
  }
}

class _MetaClanCard extends ConsumerWidget {
  const _MetaClanCard({
    required this.meta,
    required this.jovenId,
    required this.etapaId,
    required this.actividadId,
    required this.personalId,
    required this.puedeEditar,
    required this.pruebas,
    required this.fechaEvidencia,
  });

  final ClanMetaModel? meta;
  final String jovenId;
  final String etapaId;
  final String? actividadId;
  final String? personalId;
  final bool puedeEditar;
  final int pruebas;
  final DateTime? fechaEvidencia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.flag_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Meta de la actividad',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _MetaLine(label: 'Fecha meta', value: _fechaMeta(meta?.fechaMeta)),
            _MetaLine(label: 'Fecha real', value: _fechaReal(meta?.fechaReal)),
            _MetaLine(
              label: 'Pruebas',
              value: '$pruebas archivo(s) de evidencia',
            ),
            if (meta?.nota != null && meta!.nota!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Nota: ${meta!.nota}', style: theme.textTheme.bodySmall),
            ],
            if (puedeEditar) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _pickMeta(context, ref),
                    icon: const Icon(Icons.event_outlined, size: 18),
                    label: const Text('Fecha meta'),
                  ),
                  FilledButton.icon(
                    onPressed: () => _pickReal(context, ref),
                    icon: const Icon(Icons.task_alt, size: 18),
                    label: Text(
                      meta?.fechaReal == null
                          ? 'Marcar logrado'
                          : 'Cambiar fecha real',
                    ),
                  ),
                  if (fechaEvidencia != null && meta?.fechaReal == null)
                    TextButton.icon(
                      onPressed:
                          () => _save(
                            context,
                            ref,
                            fechaMeta: meta?.fechaMeta,
                            fechaReal: fechaEvidencia!.toLocal(),
                            nota: meta?.nota,
                          ),
                      icon: const Icon(Icons.history, size: 18),
                      label: const Text('Usar fecha de evidencia'),
                    ),
                  TextButton.icon(
                    onPressed: () => _editNota(context, ref),
                    icon: const Icon(Icons.notes, size: 18),
                    label: const Text('Nota'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _pickMeta(BuildContext context, WidgetRef ref) async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: meta?.fechaMeta ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      helpText: 'Fecha meta',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (selected == null || !context.mounted) return;
    await _save(
      context,
      ref,
      fechaMeta: selected,
      fechaReal: meta?.fechaReal,
      nota: meta?.nota,
    );
  }

  Future<void> _pickReal(BuildContext context, WidgetRef ref) async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: meta?.fechaReal ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      helpText: 'Fecha real',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (selected == null || !context.mounted) return;
    await _save(
      context,
      ref,
      fechaMeta: meta?.fechaMeta,
      fechaReal: selected,
      nota: meta?.nota,
    );
  }

  Future<void> _editNota(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController(text: meta?.nota ?? '');
    final result = await showDialog<String>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Nota de la meta'),
            content: TextField(
              controller: controller,
              maxLines: 4,
              maxLength: 500,
              decoration: const InputDecoration(
                hintText: 'Escribe una nota sobre la meta.',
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
    if (result == null || !context.mounted) return;
    await _save(
      context,
      ref,
      fechaMeta: meta?.fechaMeta,
      fechaReal: meta?.fechaReal,
      nota: result,
    );
  }

  Future<void> _save(
    BuildContext context,
    WidgetRef ref, {
    DateTime? fechaMeta,
    DateTime? fechaReal,
    String? nota,
  }) async {
    await ref
        .read(clanMetaControllerProvider.notifier)
        .saveMeta(
          id: meta?.id,
          jovenId: jovenId,
          etapaId: etapaId,
          actividadId: actividadId,
          personalId: personalId,
          fechaMeta: fechaMeta,
          fechaReal: fechaReal,
          nota: nota,
        );

    if (!context.mounted) return;
    final error = ref.read(clanMetaControllerProvider).error;
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppException.from(error).message)));
    }
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        children: [
          SizedBox(
            width: 86,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

class _EvidenciasPanel extends StatelessWidget {
  const _EvidenciasPanel({
    required this.evidencias,
    required this.puedeEditar,
    required this.jovenId,
    required this.onAgregar,
    required this.onEliminar,
    required this.onAbrir,
  });

  final List<EvidenciaModel> evidencias;
  final bool puedeEditar;
  final String? jovenId;
  final VoidCallback onAgregar;
  final void Function(EvidenciaModel evidencia) onEliminar;
  final void Function(EvidenciaModel evidencia) onAbrir;

  @override
  Widget build(BuildContext context) {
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
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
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
            Text(
              evidencias.first.descripcion,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 150,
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
                          onTap: () => onAbrir(evidencia),
                        ),
                        if (puedeEditar && evidencia.jovenId == jovenId)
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
                                  onPressed: () => onEliminar(evidencia),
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
            if (puedeEditar) ...[
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: onAgregar,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Agregar más fotos'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _fechaMeta(DateTime? value) =>
    value == null ? 'Sin fecha' : DateFormat('dd/MM/yyyy').format(value);

String _fechaReal(DateTime? value) =>
    value == null ? 'Pendiente' : DateFormat('dd/MM/yyyy').format(value);
