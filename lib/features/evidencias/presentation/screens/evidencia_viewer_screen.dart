import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../data/models/evidencia_model.dart';
import '../providers/evidencia_providers.dart';
import '../widgets/media_widgets.dart';

class EvidenciaViewerScreen extends ConsumerWidget {
  const EvidenciaViewerScreen({super.key, required this.evidenciaId});

  final String evidenciaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final evidenciaAsync = ref.watch(evidenciaByIdProvider(evidenciaId));

    return evidenciaAsync.when(
      loading:
          () =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
      error:
          (error, _) => Scaffold(
            appBar: AppBar(title: const Text('Evidencia')),
            body: Center(child: Text(AppException.from(error).message)),
          ),
      data: (evidencia) {
        if (evidencia == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Evidencia')),
            body: const Center(child: Text('Evidencia no encontrada.')),
          );
        }
        return _MediaViewer(evidencia: evidencia);
      },
    );
  }
}

class _MediaViewer extends ConsumerWidget {
  const _MediaViewer({required this.evidencia});

  final EvidenciaModel evidencia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final urlAsync = ref.watch(signedMediaUrlProvider(evidencia.mediaPath));

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Evidencia'),
      ),
      body: urlAsync.when(
        loading:
            () => const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
        error:
            (error, _) => Center(
              child: Text(
                AppException.from(error).message,
                style: const TextStyle(color: Colors.white),
              ),
            ),
        data: (url) {
          return SafeArea(
            child: Column(
              children: [
                Expanded(
                  child:
                      evidencia.esFoto
                          ? InteractiveViewer(
                            child: Center(
                              child: CachedNetworkImage(
                                imageUrl: url,
                                fit: BoxFit.contain,
                                placeholder:
                                    (_, __) => const Center(
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                      ),
                                    ),
                                errorWidget:
                                    (_, __, ___) => const Center(
                                      child: Icon(
                                        Icons.broken_image_outlined,
                                        color: Colors.white,
                                        size: 48,
                                      ),
                                    ),
                              ),
                            ),
                          )
                          : Center(
                            child: RemoteVideoPlayer(url: url, autoPlay: true),
                          ),
                ),
                if (evidencia.descripcion.isNotEmpty)
                  Container(
                    width: double.infinity,
                    color: Colors.black,
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      evidencia.descripcion,
                      style: const TextStyle(color: Colors.white),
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
