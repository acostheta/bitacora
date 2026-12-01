import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/enums.dart';
import '../../../core/errors/app_exception.dart';
import '../../../data/models/evidencia_model.dart';

class EvidenciaRepository {
  EvidenciaRepository(this._client);

  final SupabaseClient _client;

  static const String bucket = 'evidencias-media';

  Future<EvidenciaModel?> getByPrueba({
    required String jovenId,
    required String pruebaId,
  }) async {
    try {
      final data =
          await _client
              .from('evidencias')
              .select()
              .eq('joven_id', jovenId)
              .eq('prueba_id', pruebaId)
              .maybeSingle();
      return data == null ? null : EvidenciaModel.fromJson(data);
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudo cargar la evidencia.',
        code: error.code,
        cause: error,
      );
    }
  }

  Future<EvidenciaModel?> getById(String id) async {
    try {
      final data =
          await _client.from('evidencias').select().eq('id', id).maybeSingle();
      return data == null ? null : EvidenciaModel.fromJson(data);
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudo cargar la evidencia.',
        code: error.code,
        cause: error,
      );
    }
  }

  Future<EvidenciaModel> save({
    required String jovenId,
    required String pruebaId,
    required XFile media,
    required TipoMedia tipo,
    required String descripcion,
  }) async {
    try {
      final extension = _extensionOf(media.name, tipo);
      final contentType = _contentTypeOf(extension);
      final path = '$jovenId/$pruebaId.$extension';
      final bytes = await media.readAsBytes();

      await _client.storage
          .from(bucket)
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(upsert: true, contentType: contentType),
          );

      final data =
          await _client
              .from('evidencias')
              .upsert({
                'joven_id': jovenId,
                'prueba_id': pruebaId,
                'media_path': path,
                'media_tipo': tipo.dbValue,
                'descripcion': descripcion.trim(),
              }, onConflict: 'joven_id,prueba_id')
              .select()
              .single();

      return EvidenciaModel.fromJson(data);
    } on StorageException catch (error) {
      throw AppException(
        'No se pudo subir el archivo de la evidencia.',
        code: error.statusCode,
        cause: error,
      );
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudo guardar la evidencia.',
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
