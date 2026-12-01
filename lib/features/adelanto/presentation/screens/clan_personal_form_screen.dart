import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/clan_providers.dart';

class ClanPersonalFormScreen extends ConsumerStatefulWidget {
  const ClanPersonalFormScreen({super.key, required this.etapaId});

  final String etapaId;

  @override
  ConsumerState<ClanPersonalFormScreen> createState() =>
      _ClanPersonalFormScreenState();
}

class _ClanPersonalFormScreenState
    extends ConsumerState<ClanPersonalFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _descripcionController = TextEditingController();

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  Future<void> _save(String jovenId) async {
    if (!_formKey.currentState!.validate()) return;

    final creada = await ref
        .read(clanPersonalControllerProvider.notifier)
        .create(
          jovenId: jovenId,
          etapaId: widget.etapaId,
          nombre: _nombreController.text,
          descripcion: _descripcionController.text,
        );

    if (!mounted) return;
    if (creada == null) {
      final error = ref.read(clanPersonalControllerProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error == null
                ? 'No se pudo crear la actividad personal.'
                : AppException.from(error).message,
          ),
        ),
      );
      return;
    }

    context.pushReplacement(
      '/joven/clan/${widget.etapaId}/personal/${creada.id}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).value;
    final etapas = ref.watch(clanEtapasProvider).value ?? [];
    final controllerState = ref.watch(clanPersonalControllerProvider);

    final puedeEditar =
        profile?.rol == RolUsuario.joven && profile?.rama == RamaScout.clan;

    if (!puedeEditar) {
      return Scaffold(
        appBar: AppBar(title: const Text('Nueva actividad personal')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Esta rama está en solo lectura. Tu perfil pertenece a otra rama.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    String? etapaNombre;
    for (final etapa in etapas) {
      if (etapa.id == widget.etapaId) {
        etapaNombre = etapa.nombre;
        break;
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Nueva actividad personal')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (etapaNombre != null) Chip(label: Text(etapaNombre)),
            const SizedBox(height: 10),
            Text(
              'Crea una actividad propia',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Las etapas Fundador y Rover Ciudadano piden actividades de tu propia creación. '
              'Descríbela y luego sube la evidencia.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _nombreController,
              maxLength: 120,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nombre de la actividad',
                hintText: 'Ejemplo: Taller de robótica para mi comunidad',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'El nombre es obligatorio.';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _descripcionController,
              maxLines: 5,
              maxLength: 600,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Descripción',
                hintText: '¿Qué harás y qué aprenderás con esta actividad?',
                alignLabelWithHint: true,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'La descripción es obligatoria.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed:
                  controllerState.isLoading ? null : () => _save(profile!.id),
              icon:
                  controllerState.isLoading
                      ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : const Icon(Icons.check),
              label: const Text('Crear actividad'),
            ),
          ],
        ),
      ),
    );
  }
}
