import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/enums.dart';
import '../../../core/errors/app_exception.dart';
import '../../../data/models/indicador_logro_model.dart';

class LogrosRepository {
  LogrosRepository(this._client);

  final SupabaseClient _client;

  static const _timeout = Duration(seconds: 15);

  Future<List<IndicadorLogroModel>> getIndicadores(RamaScout rama) {
    return _guard(() async {
      final data = await _client
          .from('indicadores_logro')
          .select()
          .eq('rama', rama.dbValue)
          .order('area_orden')
          .order('orden');
      return (data as List)
          .map(
            (json) =>
                IndicadorLogroModel.fromJson(json as Map<String, dynamic>),
          )
          .toList();
    }, 'No se pudieron cargar los indicadores de logro.');
  }

  Future<Set<String>> getCompletados(String jovenId) {
    return _guard(() async {
      final data = await _client
          .from('logros_joven')
          .select('indicador_id')
          .eq('joven_id', jovenId);
      return (data as List)
          .map(
            (json) => (json as Map<String, dynamic>)['indicador_id'] as String,
          )
          .toSet();
    }, 'No se pudieron cargar tus logros.');
  }

  Future<void> marcar({required String jovenId, required String indicadorId}) {
    return _guard(
      () => _client
          .from('logros_joven')
          .upsert(
            {'joven_id': jovenId, 'indicador_id': indicadorId},
            onConflict: 'joven_id,indicador_id',
            ignoreDuplicates: true,
          ),
      'No se pudo marcar el indicador.',
    );
  }

  Future<void> desmarcar({
    required String jovenId,
    required String indicadorId,
  }) {
    return _guard(
      () => _client
          .from('logros_joven')
          .delete()
          .eq('joven_id', jovenId)
          .eq('indicador_id', indicadorId),
      'No se pudo desmarcar el indicador.',
    );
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
