import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import '../../../../data/models/evidencia_model.dart';
import '../providers/evidencia_providers.dart';

class EvidenceThumbnail extends ConsumerWidget {
  const EvidenceThumbnail({
    super.key,
    required this.evidencia,
    required this.onTap,
  });

  final EvidenciaModel evidencia;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final urlAsync = ref.watch(signedMediaUrlProvider(evidencia.mediaPath));

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child:
            evidencia.esFoto
                ? urlAsync.when(
                  loading:
                      () => Container(
                        color:
                            Theme.of(
                              context,
                            ).colorScheme.surfaceContainerHighest,
                        child: const Center(child: CircularProgressIndicator()),
                      ),
                  error:
                      (_, __) => Container(
                        color:
                            Theme.of(
                              context,
                            ).colorScheme.surfaceContainerHighest,
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                  data:
                      (url) => CachedNetworkImage(
                        imageUrl: url,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        placeholder:
                            (_, __) => Container(
                              color:
                                  Theme.of(
                                    context,
                                  ).colorScheme.surfaceContainerHighest,
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                        errorWidget:
                            (_, __, ___) => Container(
                              color:
                                  Theme.of(
                                    context,
                                  ).colorScheme.surfaceContainerHighest,
                              child: const Icon(Icons.broken_image_outlined),
                            ),
                      ),
                )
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
    );
  }
}

class RemoteEvidenceMedia extends ConsumerWidget {
  const RemoteEvidenceMedia({
    super.key,
    required this.evidencia,
    this.height = 220,
    this.onTap,
    this.autoPlay = false,
  });

  final EvidenciaModel evidencia;
  final double height;
  final VoidCallback? onTap;
  final bool autoPlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final urlAsync = ref.watch(signedMediaUrlProvider(evidencia.mediaPath));

    return urlAsync.when(
      loading:
          () => _MediaPlaceholder(
            height: height,
            child: const CircularProgressIndicator(),
          ),
      error:
          (_, __) => _MediaPlaceholder(
            height: height,
            child: const Icon(Icons.broken_image_outlined, size: 40),
          ),
      data: (url) {
        final media =
            evidencia.esFoto
                ? CachedNetworkImage(
                  imageUrl: url,
                  height: height,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder:
                      (_, __) => _MediaPlaceholder(
                        height: height,
                        child: const CircularProgressIndicator(),
                      ),
                  errorWidget:
                      (_, __, ___) => _MediaPlaceholder(
                        height: height,
                        child: const Icon(
                          Icons.broken_image_outlined,
                          size: 40,
                        ),
                      ),
                )
                : SizedBox(
                  height: height,
                  child: RemoteVideoPlayer(url: url, autoPlay: autoPlay),
                );

        return GestureDetector(
          onTap: onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: media,
          ),
        );
      },
    );
  }
}

class _MediaPlaceholder extends StatelessWidget {
  const _MediaPlaceholder({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(child: child),
    );
  }
}

class RemoteVideoPlayer extends StatefulWidget {
  const RemoteVideoPlayer({
    super.key,
    required this.url,
    this.autoPlay = false,
  });

  final String url;
  final bool autoPlay;

  @override
  State<RemoteVideoPlayer> createState() => _RemoteVideoPlayerState();
}

class _RemoteVideoPlayerState extends State<RemoteVideoPlayer> {
  VideoPlayerController? _video;
  ChewieController? _chewie;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final video = VideoPlayerController.networkUrl(Uri.parse(widget.url));
      await video.initialize();
      if (!mounted) {
        await video.dispose();
        return;
      }
      setState(() {
        _video = video;
        _chewie = ChewieController(
          videoPlayerController: video,
          autoPlay: widget.autoPlay,
          looping: false,
          allowFullScreen: true,
          materialProgressColors: ChewieProgressColors(
            playedColor: Theme.of(context).colorScheme.primary,
            handleColor: Theme.of(context).colorScheme.primary,
          ),
        );
      });
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  @override
  void dispose() {
    _chewie?.dispose();
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error) {
      return const Center(child: Icon(Icons.videocam_off_outlined, size: 36));
    }
    if (_chewie == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Chewie(controller: _chewie!);
  }
}

class LocalVideoPreview extends StatefulWidget {
  const LocalVideoPreview({super.key, required this.file});

  final XFile file;

  @override
  State<LocalVideoPreview> createState() => _LocalVideoPreviewState();
}

class _LocalVideoPreviewState extends State<LocalVideoPreview> {
  VideoPlayerController? _video;
  ChewieController? _chewie;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final video = VideoPlayerController.file(File(widget.file.path));
      await video.initialize();
      if (!mounted) {
        await video.dispose();
        return;
      }
      setState(() {
        _video = video;
        _chewie = ChewieController(
          videoPlayerController: video,
          autoPlay: false,
          looping: false,
          allowFullScreen: true,
        );
      });
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  @override
  void dispose() {
    _chewie?.dispose();
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error) {
      return const Center(child: Icon(Icons.videocam_off_outlined, size: 36));
    }
    if (_chewie == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Chewie(controller: _chewie!);
  }
}
