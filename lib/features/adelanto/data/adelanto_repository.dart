import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/enums.dart';
import '../../../core/errors/app_exception.dart';
import '../../../data/models/clan_actividad_model.dart';
import '../../../data/models/etapa_model.dart';
import '../../../data/models/evidencia_model.dart';
import '../../../data/models/prueba_model.dart';

class AdelantoRepository {
  AdelantoRepository(this._client);

  final SupabaseClient _client;

  Future<List<EtapaModel>> getEtapas(RamaScout rama) async {
    try {
      final data = await _client
          .from('etapas')
          .select()
          .eq('rama', rama.dbValue)
          .order('orden');
      return (data as List)
          .map((json) => EtapaModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudieron cargar las etapas.',
        code: error.code,
        cause: error,
      );
    }
  }

  Future<List<PruebaModel>> getPruebas(RamaScout rama) async {
    try {
      final data = await _client
          .from('pruebas')
          .select('*, etapas!inner(rama)')
          .eq('etapas.rama', rama.dbValue)
          .order('orden');
      return (data as List)
          .map((json) => PruebaModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudieron cargar las pruebas.',
        code: error.code,
        cause: error,
      );
    }
  }

  Future<List<ClanActividadModel>> getClanActividades() async {
    try {
      final data = await _client
          .from('clan_actividades')
          .select()
          .order('area_orden')
          .order('subarea_orden')
          .order('orden');
      return (data as List)
          .map(
            (json) => ClanActividadModel.fromJson(json as Map<String, dynamic>),
          )
          .toList();
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudo cargar el catálogo de Clan.',
        code: error.code,
        cause: error,
      );
    }
  }

  Future<PruebaModel?> getPruebaById(String id) async {
    try {
      final data =
          await _client.from('pruebas').select().eq('id', id).maybeSingle();
      return data == null ? null : PruebaModel.fromJson(data);
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudo cargar la prueba.',
        code: error.code,
        cause: error,
      );
    }
  }

  Future<List<EvidenciaModel>> getEvidenciasJoven(String jovenId) async {
    try {
      final data = await _client
          .from('evidencias')
          .select()
          .eq('joven_id', jovenId);
      return (data as List)
          .map((json) => EvidenciaModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudieron cargar las evidencias.',
        code: error.code,
        cause: error,
      );
    }
  }
}
