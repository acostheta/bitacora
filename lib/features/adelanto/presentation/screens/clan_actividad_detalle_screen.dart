import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../data/models/clan_actividad_model.dart';
import '../../../../data/models/clan_actividad_personal_model.dart';
import '../../../../data/models/etapa_model.dart';
import '../../../../data/models/evidencia_model.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../evidencias/presentation/widgets/media_widgets.dart';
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

class _EvidenciasPanel extends StatelessWidget {
  const _EvidenciasPanel({
    required this.evidencias,
    required this.puedeEditar,
    required this.onAgregar,
    required this.onEliminar,
    required this.onAbrir,
  });

  final List<EvidenciaModel> evidencias;
  final bool puedeEditar;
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
                        if (puedeEditar)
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
