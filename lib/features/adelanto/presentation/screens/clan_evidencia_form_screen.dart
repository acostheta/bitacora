import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../data/models/clan_actividad_model.dart';
import '../../../../data/models/clan_actividad_personal_model.dart';
import '../../../../data/models/etapa_model.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../evidencias/data/evidencia_repository.dart';
import '../../../evidencias/presentation/providers/evidencia_providers.dart';
import '../../../evidencias/presentation/widgets/media_widgets.dart';
import '../../../evidencias/presentation/widgets/participantes_selector.dart';
import '../providers/adelanto_providers.dart';
import '../providers/clan_providers.dart';

enum _PickOption { fotoCamara, fotoGaleria, videoCamara, videoGaleria }

class ClanEvidenciaFormScreen extends ConsumerStatefulWidget {
  const ClanEvidenciaFormScreen({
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
  ConsumerState<ClanEvidenciaFormScreen> createState() =>
      _ClanEvidenciaFormScreenState();
}

class _ClanEvidenciaFormScreenState
    extends ConsumerState<ClanEvidenciaFormScreen> {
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

  Future<void> _save(String jovenId) async {
    if (!_formKey.currentState!.validate()) return;
    if (_uploads.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona al menos una foto o video.')),
      );
      return;
    }

    await ref
        .read(clanEvidenciaControllerProvider.notifier)
        .saveMany(
          jovenId: jovenId,
          etapaId: widget.etapaId,
          actividadId: widget.actividadId,
          personalId: widget.personalId,
          uploads: List.of(_uploads),
          descripcion: _descripcionController.text,
          participantes: _participantes.toList(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).value;
    final etapas = ref.watch(clanEtapasProvider).value ?? [];
    final actividades = ref.watch(clanActividadesProvider).value ?? [];
    final personales = ref.watch(clanPersonalesJovenProvider).value ?? [];
    final controllerState = ref.watch(clanEvidenciaControllerProvider);
    final miembrosAsync = ref.watch(miembrosEtiquetablesProvider);

    ref.listen(clanEvidenciaControllerProvider, (previous, next) {
      if (next is AsyncData && previous is AsyncLoading) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Evidencias guardadas.')));
        context.pop();
      }
    });

    final etapa = _buscarEtapa(etapas, widget.etapaId);
    final actividad = _buscarActividad(actividades, widget.actividadId);
    final personal = _buscarPersonal(personales, widget.personalId);

    final nombre = widget.esPersonal ? personal?.nombre : actividad?.nombre;
    final descripcionActividad =
        widget.esPersonal ? personal?.descripcion : actividad?.descripcion;

    final puedeEditar =
        profile?.rol == RolUsuario.joven && profile?.rama == RamaScout.clan;

    if (!puedeEditar) {
      return Scaffold(
        appBar: AppBar(title: const Text('Evidencias de la actividad')),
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

    final error =
        controllerState.hasError
            ? AppException.from(controllerState.error!).message
            : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Evidencias de la actividad')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (etapa != null) Chip(label: Text(etapa.nombre)),
            const SizedBox(height: 8),
            Text(
              nombre ?? 'Actividad de Clan',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (descripcionActividad != null) ...[
              const SizedBox(height: 6),
              Text(
                descripcionActividad,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 16),
            if (_uploads.isEmpty)
              InkWell(
                onTap: _chooseMedia,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 190,
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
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
                        'Puedes subir varios archivos. Cada foto hasta 10 MB.',
                        style: TextStyle(fontSize: 12),
                        textAlign: TextAlign.center,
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
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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
                                  () =>
                                      setState(() => _uploads.removeAt(index)),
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
            if (!widget.esPersonal)
              ParticipantesSelector(
                miembros: miembrosAsync.value ?? const [],
                seleccionados: _participantes,
                cargando: miembrosAsync.isLoading,
                error:
                    miembrosAsync.hasError
                        ? AppException.from(miembrosAsync.error!).message
                        : null,
                ayuda:
                    'Puedes etiquetar a tu equipo y a miembros de tu Clan. La evidencia contará para todos.',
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
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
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
                      : const Icon(Icons.cloud_upload_outlined),
              label: Text(
                _uploads.isEmpty
                    ? 'Guardar evidencia'
                    : 'Guardar ${_uploads.length} archivo(s)',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

EtapaModel? _buscarEtapa(List<EtapaModel> etapas, String id) {
  for (final etapa in etapas) {
    if (etapa.id == id) return etapa;
  }
  return null;
}

ClanActividadModel? _buscarActividad(
  List<ClanActividadModel> actividades,
  String? id,
) {
  if (id == null) return null;
  for (final actividad in actividades) {
    if (actividad.id == id) return actividad;
  }
  return null;
}

ClanActividadPersonalModel? _buscarPersonal(
  List<ClanActividadPersonalModel> personales,
  String? id,
) {
  if (id == null) return null;
  for (final personal in personales) {
    if (personal.id == id) return personal;
  }
  return null;
}
