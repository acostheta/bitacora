import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../adelanto/presentation/providers/adelanto_providers.dart';
import '../../../adelanto/presentation/providers/rama_seleccionada_provider.dart';
import '../../data/evidencia_repository.dart';
import '../providers/evidencia_providers.dart';
import '../widgets/media_widgets.dart';
import '../widgets/participantes_selector.dart';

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
  final List<EvidenciaUpload> _uploads = [];
  final Set<String> _participantes = {};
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
                  title: const Text('Elegir varias fotos'),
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
    switch (option) {
      case _PickOption.fotoCamara:
        final file = await picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 82,
          maxWidth: 1600,
        );
        if (file != null) await _addUpload(file, TipoMedia.foto);
      case _PickOption.fotoGaleria:
        final files = await picker.pickMultiImage(
          imageQuality: 82,
          maxWidth: 1600,
        );
        for (final file in files) {
          await _addUpload(file, TipoMedia.foto);
        }
      case _PickOption.videoCamara:
        final file = await picker.pickVideo(
          source: ImageSource.camera,
          maxDuration: const Duration(seconds: 60),
        );
        if (file != null) await _addUpload(file, TipoMedia.video);
      case _PickOption.videoGaleria:
        final file = await picker.pickVideo(
          source: ImageSource.gallery,
          maxDuration: const Duration(seconds: 60),
        );
        if (file != null) await _addUpload(file, TipoMedia.video);
    }
  }

  Future<void> _addUpload(XFile file, TipoMedia tipo) async {
    final size = await file.length();
    final max = tipo == TipoMedia.video ? _maxVideoBytes : _maxFotoBytes;
    if (size > max) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tipo == TipoMedia.video
                ? 'El video ${file.name} supera los 50 MB.'
                : 'La foto ${file.name} supera los 10 MB.',
          ),
        ),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _uploads.add(EvidenciaUpload(file: file, tipo: tipo)));
  }

  Future<void> _save(String jovenId, String pruebaId) async {
    if (!_formKey.currentState!.validate()) return;
    if (_uploads.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona al menos una foto o video.')),
      );
      return;
    }

    await ref
        .read(evidenciaControllerProvider.notifier)
        .saveMany(
          jovenId: jovenId,
          pruebaId: pruebaId,
          uploads: List.of(_uploads),
          descripcion: _descripcionController.text,
          participantes: _participantes.toList(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final pruebaAsync = ref.watch(pruebaByIdProvider(widget.pruebaId));
    final profile = ref.watch(currentProfileProvider).value;
    final ramaSeleccionada = ref.watch(ramaSeleccionadaProvider);
    final puedeEditar = profile?.rama == ramaSeleccionada;
    final controllerState = ref.watch(evidenciaControllerProvider);
    final miembrosAsync = ref.watch(miembrosEtiquetablesProvider);

    ref.listen(evidenciaControllerProvider, (previous, next) {
      if (next is AsyncData && previous is AsyncLoading) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Evidencias guardadas.')));
        context.pop();
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Evidencias de la prueba')),
      body: pruebaAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (error, _) => Center(child: Text(AppException.from(error).message)),
        data: (prueba) {
          if (prueba == null || profile == null) {
            return const Center(child: Text('No se encontró la prueba.'));
          }

          if (!puedeEditar) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Esta rama está en solo lectura. Tu perfil pertenece a otra rama.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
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
                    color: Theme.of(context).colorScheme.primary,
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
                if (_uploads.isEmpty)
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
                          Text('Seleccionar fotos o videos'),
                          SizedBox(height: 4),
                          Text(
                            'Puedes subir varias fotos. Cada foto hasta 10 MB.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _uploads.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 1,
                        ),
                    itemBuilder: (context, index) {
                      final upload = _uploads[index];
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child:
                                upload.tipo == TipoMedia.foto
                                    ? LocalPhotoPreview(file: upload.file)
                                    : Container(
                                      color: Colors.black87,
                                      child: const Center(
                                        child: Icon(
                                          Icons.play_circle_fill,
                                          color: Colors.white,
                                          size: 46,
                                        ),
                                      ),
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
                                  tooltip: 'Quitar archivo',
                                  onPressed:
                                      () => setState(
                                        () => _uploads.removeAt(index),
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
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _chooseMedia,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('Agregar más archivos'),
                  ),
                ],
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
                ParticipantesSelector(
                  miembros: miembrosAsync.value ?? const [],
                  seleccionados: _participantes,
                  cargando: miembrosAsync.isLoading,
                  error:
                      miembrosAsync.hasError
                          ? AppException.from(miembrosAsync.error!).message
                          : null,
                  ayuda: _ayudaParticipantes(ramaSeleccionada),
                  onChanged:
                      (value) => setState(() {
                        _participantes
                          ..clear()
                          ..addAll(value);
                      }),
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
                  label: Text(
                    _uploads.isEmpty
                        ? 'Guardar evidencia'
                        : 'Guardar ${_uploads.length} archivo(s)',
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

String _ayudaParticipantes(RamaScout rama) {
  switch (rama) {
    case RamaScout.manada:
      return 'Puedes etiquetar a otros miembros de tu Manada. La evidencia contará para todos.';
    case RamaScout.tropa:
      return 'Puedes etiquetar a miembros de tu patrulla. La evidencia contará para todos.';
    case RamaScout.comunidad:
      return 'Puedes etiquetar a miembros de tu Comunidad. La evidencia contará para todos.';
    case RamaScout.clan:
      return 'Puedes etiquetar a tu equipo y a miembros de tu Clan. La evidencia contará para todos.';
  }
}
