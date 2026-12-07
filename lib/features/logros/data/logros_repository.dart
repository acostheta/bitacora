import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/enums.dart';
import '../../../core/errors/app_exception.dart';
import '../../../data/models/indicador_logro_model.dart';
import '../../../data/models/logro_joven_model.dart';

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

  Future<List<LogroJovenModel>> getLogros(String jovenId) {
    return _guard(() async {
      final data = await _client
          .from('logros_joven')
          .select()
          .eq('joven_id', jovenId)
          .order('created_at');
      return (data as List)
          .map((json) => LogroJovenModel.fromJson(json as Map<String, dynamic>))
          .toList();
    }, 'No se pudieron cargar tus logros.');
  }

  Future<void> saveLogro({
    required String jovenId,
    required String indicadorId,
    required String etapaId,
    DateTime? fechaMeta,
    DateTime? fechaReal,
    String? nota,
  }) {
    return _guard(
      () => _client.from('logros_joven').upsert({
        'joven_id': jovenId,
        'indicador_id': indicadorId,
        'etapa_id': etapaId,
        'fecha_meta': fechaMeta == null ? null : _dateOnly(fechaMeta),
        'fecha_real': fechaReal == null ? null : _dateOnly(fechaReal),
        'nota': nota == null || nota.trim().isEmpty ? null : nota.trim(),
      }, onConflict: 'joven_id,indicador_id'),
      'No se pudo guardar el indicador.',
    );
  }

  Future<void> deleteLogro({
    required String jovenId,
    required String indicadorId,
  }) {
    return _guard(
      () => _client
          .from('logros_joven')
          .delete()
          .eq('joven_id', jovenId)
          .eq('indicador_id', indicadorId),
      'No se pudo quitar el indicador de la etapa.',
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
      final detalle = error.message.trim();
      throw AppException(
        detalle.isEmpty ? message : detalle,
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
}
