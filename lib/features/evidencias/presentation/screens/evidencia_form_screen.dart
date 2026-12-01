import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/theme.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../adelanto/presentation/providers/adelanto_providers.dart';
import '../providers/evidencia_providers.dart';
import '../widgets/media_widgets.dart';

enum _PickOption { fotoCamara, fotoGaleria, videoCamara, videoGaleria }

class EvidenciaFormScreen extends ConsumerStatefulWidget {
  const EvidenciaFormScreen({super.key, required this.pruebaId});

  final String pruebaId;

  @override
  ConsumerState<EvidenciaFormScreen> createState() =>
      _EvidenciaFormScreenState();
}

class _EvidenciaFormScreenState extends ConsumerState<EvidenciaFormScreen> {
  static const int _maxFotoBytes = 10 * 1024 * 1024;
  static const int _maxVideoBytes = 50 * 1024 * 1024;

  final _formKey = GlobalKey<FormState>();
  final _descripcionController = TextEditingController();
  XFile? _media;
  TipoMedia? _tipo;
  Uint8List? _fotoBytes;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final descripcion =
        GoRouterState.of(context).uri.queryParameters['descripcion'];
    _descripcionController.text = descripcion ?? '';
    _initialized = true;
  }

  @override
  void dispose() {
    _descripcionController.dispose();
    super.dispose();
  }

  Future<void> _chooseMedia() async {
    final option = await showModalBottomSheet<_PickOption>(
      context: context,
      showDragHandle: true,
      builder:
          (context) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('Tomar foto'),
                  onTap: () => Navigator.pop(context, _PickOption.fotoCamara),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Elegir foto de la galería'),
                  onTap: () => Navigator.pop(context, _PickOption.fotoGaleria),
                ),
                ListTile(
                  leading: const Icon(Icons.videocam_outlined),
                  title: const Text('Grabar video'),
                  onTap: () => Navigator.pop(context, _PickOption.videoCamara),
                ),
                ListTile(
                  leading: const Icon(Icons.video_library_outlined),
                  title: const Text('Elegir video de la galería'),
                  onTap: () => Navigator.pop(context, _PickOption.videoGaleria),
                ),
              ],
            ),
          ),
    );

    if (option == null) return;

    final picker = ImagePicker();
    final esVideo =
        option == _PickOption.videoCamara || option == _PickOption.videoGaleria;

    final XFile? file =
        esVideo
            ? await picker.pickVideo(
              source:
                  option == _PickOption.videoCamara
                      ? ImageSource.camera
                      : ImageSource.gallery,
              maxDuration: const Duration(seconds: 60),
            )
            : await picker.pickImage(
              source:
                  option == _PickOption.fotoCamara
                      ? ImageSource.camera
                      : ImageSource.gallery,
              imageQuality: 82,
              maxWidth: 1600,
            );

    if (file == null) return;

    final size = await file.length();
    final max = esVideo ? _maxVideoBytes : _maxFotoBytes;
    if (size > max) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            esVideo
                ? 'El video supera los 50 MB permitidos.'
                : 'La foto supera los 10 MB permitidos.',
          ),
        ),
      );
      return;
    }

    final bytes = esVideo ? null : await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _media = file;
      _tipo = esVideo ? TipoMedia.video : TipoMedia.foto;
      _fotoBytes = bytes;
    });
  }

  Future<void> _save(String jovenId, String pruebaId) async {
    if (!_formKey.currentState!.validate()) return;
    if (_media == null || _tipo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona una foto o un video.')),
      );
      return;
    }

    await ref
        .read(evidenciaControllerProvider.notifier)
        .save(
          jovenId: jovenId,
          pruebaId: pruebaId,
          media: _media!,
          tipo: _tipo!,
          descripcion: _descripcionController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final pruebaAsync = ref.watch(pruebaByIdProvider(widget.pruebaId));
    final profile = ref.watch(currentProfileProvider).value;
    final controllerState = ref.watch(evidenciaControllerProvider);

    ref.listen(evidenciaControllerProvider, (previous, next) {
      if (next is AsyncData && previous is AsyncLoading) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Evidencia guardada.')));
        context.pop();
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(_media == null ? 'Subir evidencia' : 'Cambiar evidencia'),
      ),
      body: pruebaAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (error, _) => Center(child: Text(AppException.from(error).message)),
        data: (prueba) {
          if (prueba == null || profile == null) {
            return const Center(child: Text('No se encontró el requisito.'));
          }

          final error =
              controllerState.hasError
                  ? AppException.from(controllerState.error!).message
                  : null;

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  prueba.grupo,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.verde,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  prueba.nombre,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                if (_media == null)
                  InkWell(
                    onTap: _chooseMedia,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      height: 190,
                      decoration: BoxDecoration(
                        color:
                            Theme.of(
                              context,
                            ).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo_outlined, size: 42),
                          SizedBox(height: 8),
                          Text('Seleccionar foto o video'),
                          SizedBox(height: 4),
                          Text(
                            'Foto hasta 10 MB · Video hasta 60 s / 50 MB',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_tipo == TipoMedia.foto && _fotoBytes != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.memory(
                            _fotoBytes!,
                            height: 220,
                            fit: BoxFit.cover,
                          ),
                        )
                      else
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: SizedBox(
                            height: 220,
                            child: LocalVideoPreview(file: _media!),
                          ),
                        ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _chooseMedia,
                        icon: const Icon(Icons.swap_horiz),
                        label: const Text('Cambiar archivo'),
                      ),
                    ],
                  ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _descripcionController,
                  maxLines: 4,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Descripción',
                    hintText: 'Cuenta qué hiciste y cómo lo lograste.',
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'La descripción es obligatoria.';
                    }
                    return null;
                  },
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed:
                      controllerState.isLoading
                          ? null
                          : () => _save(profile.id, prueba.id),
                  icon:
                      controllerState.isLoading
                          ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                          : const Icon(Icons.cloud_upload_outlined),
                  label: const Text('Guardar evidencia'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
