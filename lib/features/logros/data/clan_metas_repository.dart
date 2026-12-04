import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';
import '../../../data/models/clan_meta_model.dart';

class ClanMetasRepository {
  ClanMetasRepository(this._client);

  final SupabaseClient _client;

  static const _timeout = Duration(seconds: 15);

  Future<List<ClanMetaModel>> getMetas(String jovenId) {
    return _guard(() async {
      final data = await _client
          .from('clan_metas_joven')
          .select()
          .eq('joven_id', jovenId)
          .order('created_at');
      return (data as List)
          .map((json) => ClanMetaModel.fromJson(json as Map<String, dynamic>))
          .toList();
    }, 'No se pudieron cargar las metas de Clan.');
  }

  Future<ClanMetaModel> saveMeta({
    String? id,
    required String jovenId,
    required String etapaId,
    String? actividadId,
    String? personalId,
    DateTime? fechaMeta,
    DateTime? fechaReal,
    String? nota,
  }) {
    return _guard(() async {
      final values = {
        'joven_id': jovenId,
        'etapa_id': etapaId,
        'actividad_id': actividadId,
        'personal_id': personalId,
        'fecha_meta': fechaMeta == null ? null : _dateOnly(fechaMeta),
        'fecha_real': fechaReal == null ? null : _dateOnly(fechaReal),
        'nota': nota == null || nota.trim().isEmpty ? null : nota.trim(),
      };

      final data =
          id == null
              ? await _client
                  .from('clan_metas_joven')
                  .insert(values)
                  .select()
                  .single()
              : await _client
                  .from('clan_metas_joven')
                  .update(values)
                  .eq('id', id)
                  .select()
                  .single();

      return ClanMetaModel.fromJson(data);
    }, 'No se pudo guardar la meta de Clan.');
  }

  Future<void> deleteMeta(String id) {
    return _guard(
      () => _client.from('clan_metas_joven').delete().eq('id', id),
      'No se pudo eliminar la meta de Clan.',
    );
  }

  String _dateOnly(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  Future<T> _guard<T>(Future<T> Function() action, String message) async {
    try {
      return await action().timeout(_timeout);
    } on TimeoutException {
      throw const AppException(
        'La conexión tardó demasiado. Revisa tu internet e intenta de nuevo.',
      );
    } on PostgrestException catch (error) {
      throw AppException(message, code: error.code, cause: error);
    } on Exception catch (error) {
      throw AppException(
        'No pudimos conectar con el servidor. Revisa tu internet e intenta de nuevo.',
        cause: error,
      );
    }
  }
}
