import 'dart:async';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/enums.dart';
import '../../../core/errors/app_exception.dart';
import '../../../data/models/evidencia_model.dart';
import '../../../data/models/miembro_etiquetable_model.dart';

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

  Future<List<MiembroEtiquetableModel>> getMiembrosEtiquetables() async {
    try {
      final data = await _client.rpc('miembros_etiquetables').timeout(_timeout);
      return (data as List)
          .map(
            (json) =>
                MiembroEtiquetableModel.fromJson(json as Map<String, dynamic>),
          )
          .toList();
    } on TimeoutException {
      throw const AppException(
        'La conexión tardó demasiado. Revisa tu internet e intenta de nuevo.',
      );
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudieron cargar los miembros de tu unidad.',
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

  Future<List<EvidenciaModel>> getByPrueba({
    required String jovenId,
    required String pruebaId,
  }) async {
    try {
      final propias = await _client
          .from('evidencias')
          .select()
          .eq('joven_id', jovenId)
          .eq('prueba_id', pruebaId)
          .order('created_at')
          .timeout(_timeout);

      final compartidas = await _getCompartidas(
        jovenId: jovenId,
        pruebaId: pruebaId,
      );

      return _mergeEvidencias(propias as List, compartidas);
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
      final propias = await _client
          .from('evidencias')
          .select()
          .eq('joven_id', jovenId)
          .not('clan_etapa_id', 'is', null)
          .order('created_at')
          .timeout(_timeout);

      final compartidas = await _getCompartidas(
        jovenId: jovenId,
        soloClan: true,
      );

      return _mergeEvidencias(propias as List, compartidas);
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

  Future<List<String>> _participantEvidenceIds(String jovenId) async {
    final data = await _client
        .from('evidencia_participantes')
        .select('evidencia_id')
        .eq('joven_id', jovenId)
        .timeout(_timeout);
    return (data as List)
        .map((json) => json['evidencia_id'] as String)
        .toList();
  }

  Future<List<EvidenciaModel>> _getCompartidas({
    required String jovenId,
    String? pruebaId,
    bool soloClan = false,
  }) async {
    final ids = await _participantEvidenceIds(jovenId);
    if (ids.isEmpty) return [];

    final query = _client
        .from('evidencias')
        .select()
        .inFilter('id', ids)
        .isFilter('clan_personal_id', null);

    final data =
        pruebaId != null
            ? await query
                .eq('prueba_id', pruebaId)
                .order('created_at')
                .timeout(_timeout)
            : soloClan
            ? await query
                .not('clan_etapa_id', 'is', null)
                .order('created_at')
                .timeout(_timeout)
            : await query.order('created_at').timeout(_timeout);

    return (data as List)
        .map((json) => EvidenciaModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  List<EvidenciaModel> _mergeEvidencias(
    List propias,
    List<EvidenciaModel> compartidas,
  ) {
    final porId = <String, EvidenciaModel>{};
    for (final json in propias) {
      final evidencia = EvidenciaModel.fromJson(json as Map<String, dynamic>);
      porId[evidencia.id] = evidencia;
    }
    for (final evidencia in compartidas) {
      porId[evidencia.id] = evidencia;
    }
    final lista =
        porId.values.toList()..sort((a, b) {
          final fechaA = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final fechaB = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return fechaA.compareTo(fechaB);
        });
    return lista;
  }

  Future<List<EvidenciaModel>> saveMany({
    required String jovenId,
    required String pruebaId,
    required List<EvidenciaUpload> uploads,
    required String descripcion,
    List<String> participantes = const [],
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
        await _guardarParticipantes(data['id'] as String, participantes);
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
    List<String> participantes = const [],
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
        await _guardarParticipantes(data['id'] as String, participantes);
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

  Future<void> _guardarParticipantes(
    String evidenciaId,
    List<String> participantes,
  ) async {
    final ids = participantes.toSet().toList();
    if (ids.isEmpty) return;

    try {
      await _client.from('evidencia_participantes').insert([
        for (final jovenId in ids)
          {'evidencia_id': evidenciaId, 'joven_id': jovenId},
      ]);
    } on PostgrestException {
      // Si la etiqueta falla, no dejamos una evidencia huérfana.
      await _client.from('evidencias').delete().eq('id', evidenciaId);
      rethrow;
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
