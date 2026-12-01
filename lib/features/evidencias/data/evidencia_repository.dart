import 'dart:async';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/enums.dart';
import '../../../core/errors/app_exception.dart';
import '../../../data/models/evidencia_model.dart';

class EvidenciaUpload {
  const EvidenciaUpload({required this.file, required this.tipo});

  final XFile file;
  final TipoMedia tipo;
}

class EvidenciaRepository {
  EvidenciaRepository(this._client);

  final SupabaseClient _client;

  static const String bucket = 'evidencias-media';
  static const _timeout = Duration(seconds: 15);

  Future<List<EvidenciaModel>> getByPrueba({
    required String jovenId,
    required String pruebaId,
  }) async {
    try {
      final data = await _client
          .from('evidencias')
          .select()
          .eq('joven_id', jovenId)
          .eq('prueba_id', pruebaId)
          .order('created_at')
          .timeout(_timeout);
      return (data as List)
          .map((json) => EvidenciaModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } on TimeoutException {
      throw const AppException(
        'La conexión tardó demasiado. Revisa tu internet e intenta de nuevo.',
      );
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudieron cargar las evidencias.',
        code: error.code,
        cause: error,
      );
    } on Exception catch (error) {
      throw AppException(
        'No pudimos conectar con el servidor. Revisa tu internet e intenta de nuevo.',
        cause: error,
      );
    }
  }

  Future<List<EvidenciaModel>> getClanByJoven(String jovenId) async {
    try {
      final data = await _client
          .from('evidencias')
          .select()
          .eq('joven_id', jovenId)
          .not('clan_etapa_id', 'is', null)
          .order('created_at')
          .timeout(_timeout);
      return (data as List)
          .map((json) => EvidenciaModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } on TimeoutException {
      throw const AppException(
        'La conexión tardó demasiado. Revisa tu internet e intenta de nuevo.',
      );
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudieron cargar las evidencias de Clan.',
        code: error.code,
        cause: error,
      );
    } on Exception catch (error) {
      throw AppException(
        'No pudimos conectar con el servidor. Revisa tu internet e intenta de nuevo.',
        cause: error,
      );
    }
  }

  Future<EvidenciaModel?> getById(String id) async {
    try {
      final data = await _client
          .from('evidencias')
          .select()
          .eq('id', id)
          .maybeSingle()
          .timeout(_timeout);
      return data == null ? null : EvidenciaModel.fromJson(data);
    } on TimeoutException {
      throw const AppException(
        'La conexión tardó demasiado. Revisa tu internet e intenta de nuevo.',
      );
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudo cargar la evidencia.',
        code: error.code,
        cause: error,
      );
    } on Exception catch (error) {
      throw AppException(
        'No pudimos conectar con el servidor. Revisa tu internet e intenta de nuevo.',
        cause: error,
      );
    }
  }

  Future<List<EvidenciaModel>> saveMany({
    required String jovenId,
    required String pruebaId,
    required List<EvidenciaUpload> uploads,
    required String descripcion,
  }) async {
    final creadas = <EvidenciaModel>[];
    final stamp = DateTime.now().microsecondsSinceEpoch;

    try {
      for (var i = 0; i < uploads.length; i++) {
        final upload = uploads[i];
        final extension = _extensionOf(upload.file.name, upload.tipo);
        final contentType = _contentTypeOf(extension);
        final path = '$jovenId/${pruebaId}_${stamp}_$i.$extension';
        final bytes = await upload.file.readAsBytes();

        await _client.storage
            .from(bucket)
            .uploadBinary(
              path,
              bytes,
              fileOptions: FileOptions(upsert: false, contentType: contentType),
            );

        final data =
            await _client
                .from('evidencias')
                .insert({
                  'joven_id': jovenId,
                  'prueba_id': pruebaId,
                  'media_path': path,
                  'media_tipo': upload.tipo.dbValue,
                  'descripcion': descripcion.trim(),
                })
                .select()
                .single();

        creadas.add(EvidenciaModel.fromJson(data));
      }

      return creadas;
    } on StorageException catch (error) {
      throw AppException(
        'No se pudo subir uno de los archivos de la evidencia.',
        code: error.statusCode,
        cause: error,
      );
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudo guardar una de las evidencias.',
        code: error.code,
        cause: error,
      );
    }
  }

  Future<List<EvidenciaModel>> saveClanMany({
    required String jovenId,
    required String etapaId,
    String? actividadId,
    String? personalId,
    required List<EvidenciaUpload> uploads,
    required String descripcion,
  }) async {
    assert(
      (actividadId != null) ^ (personalId != null),
      'Debe indicarse una actividad de Clan o una personal.',
    );

    final creadas = <EvidenciaModel>[];
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final referencia = actividadId ?? personalId!;

    try {
      for (var i = 0; i < uploads.length; i++) {
        final upload = uploads[i];
        final extension = _extensionOf(upload.file.name, upload.tipo);
        final contentType = _contentTypeOf(extension);
        final path =
            '$jovenId/clan_${etapaId}_${referencia}_${stamp}_$i.$extension';
        final bytes = await upload.file.readAsBytes();

        await _client.storage
            .from(bucket)
            .uploadBinary(
              path,
              bytes,
              fileOptions: FileOptions(upsert: false, contentType: contentType),
            );

        final data =
            await _client
                .from('evidencias')
                .insert({
                  'joven_id': jovenId,
                  'clan_etapa_id': etapaId,
                  'clan_actividad_id': actividadId,
                  'clan_personal_id': personalId,
                  'media_path': path,
                  'media_tipo': upload.tipo.dbValue,
                  'descripcion': descripcion.trim(),
                })
                .select()
                .single();

        creadas.add(EvidenciaModel.fromJson(data));
      }

      return creadas;
    } on StorageException catch (error) {
      throw AppException(
        'No se pudo subir uno de los archivos de la evidencia.',
        code: error.statusCode,
        cause: error,
      );
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudo guardar una de las evidencias.',
        code: error.code,
        cause: error,
      );
    }
  }

  Future<void> delete(EvidenciaModel evidencia) async {
    try {
      try {
        await _client.storage.from(bucket).remove([evidencia.mediaPath]);
      } on StorageException {
        // Si el archivo ya no existe, igual borramos la fila.
      }

      await _client.from('evidencias').delete().eq('id', evidencia.id);
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudo eliminar la evidencia.',
        code: error.code,
        cause: error,
      );
    }
  }

  Future<String> signedUrl(String mediaPath) async {
    try {
      return await _client.storage
          .from(bucket)
          .createSignedUrl(mediaPath, 3600);
    } on StorageException catch (error) {
      throw AppException(
        'No se pudo abrir el archivo de la evidencia.',
        code: error.statusCode,
        cause: error,
      );
    }
  }

  String _extensionOf(String name, TipoMedia tipo) {
    final parts = name.split('.');
    final extension = parts.length < 2 ? '' : parts.last.toLowerCase();
    const conocidas = ['jpg', 'jpeg', 'png', 'webp', 'mp4', 'mov', 'm4v'];
    if (conocidas.contains(extension)) return extension;
    return tipo == TipoMedia.foto ? 'jpg' : 'mp4';
  }

  String _contentTypeOf(String extension) {
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'mov':
        return 'video/quicktime';
      case 'm4v':
        return 'video/x-m4v';
      case 'mp4':
        return 'video/mp4';
      default:
        return 'image/jpeg';
    }
  }
}
