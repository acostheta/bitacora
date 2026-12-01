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

class PruebaDetalleScreen extends ConsumerWidget {
  const PruebaDetalleScreen({super.key, required this.pruebaId});

  final String pruebaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pruebaAsync = ref.watch(pruebaByIdProvider(pruebaId));
    final etapas = ref.watch(etapasTropaProvider).value ?? [];
    final profile = ref.watch(currentProfileProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Requisito')),
      body: pruebaAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (error, _) => Center(child: Text(AppException.from(error).message)),
        data: (prueba) {
          if (prueba == null) {
            return const Center(child: Text('Requisito no encontrado.'));
          }

          EtapaModel? etapa;
          for (final item in etapas) {
            if (item.id == prueba.etapaId) {
              etapa = item;
              break;
            }
          }

          final evidenciaAsync =
              profile == null
                  ? null
                  : ref.watch(
                    evidenciaPorPruebaProvider((
                      jovenId: profile.id,
                      pruebaId: prueba.id,
                    )),
                  );

          return ListView(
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
              if (evidenciaAsync == null)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No se encontró el perfil del joven.'),
                  ),
                )
              else
                _EvidenceSection(
                  prueba: prueba,
                  evidenciaAsync: evidenciaAsync,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _EvidenceSection extends ConsumerWidget {
  const _EvidenceSection({required this.prueba, required this.evidenciaAsync});

  final PruebaModel prueba;
  final AsyncValue<EvidenciaModel?> evidenciaAsync;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controllerState = ref.watch(evidenciaControllerProvider);

    return evidenciaAsync.when(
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
      data: (evidencia) {
        if (evidencia == null) {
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
                    'Aún no has subido evidencia para este requisito.',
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

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RemoteEvidenceMedia(
                  evidencia: evidencia,
                  onTap: () => context.push('/joven/evidencia/${evidencia.id}'),
                ),
                const SizedBox(height: 12),
                Text(
                  evidencia.descripcion,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 6),
                if (evidencia.createdAt != null)
                  Text(
                    'Subida el ${DateFormat('dd/MM/yyyy').format(evidencia.createdAt!.toLocal())}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed:
                          controllerState.isLoading
                              ? null
                              : () => _openForm(context, evidencia.descripcion),
                      icon: const Icon(Icons.swap_horiz),
                      label: const Text('Reemplazar'),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed:
                          controllerState.isLoading
                              ? null
                              : () => _delete(context, ref, evidencia),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Eliminar'),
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
    context.push('/joven/requisito/${prueba.id}/evidencia$query');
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
            content: const Text(
              'La prueba volverá a quedar pendiente. ¿Quieres continuar?',
            ),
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
