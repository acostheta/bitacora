import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/enums.dart';
import '../../../core/errors/app_exception.dart';
import '../../../data/models/clan_actividad_model.dart';
import '../../../data/models/clan_actividad_personal_model.dart';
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

  Future<List<ClanActividadPersonalModel>> getClanPersonales(
    String jovenId,
  ) async {
    try {
      final data = await _client
          .from('clan_actividades_personales')
          .select()
          .eq('joven_id', jovenId)
          .order('created_at');
      return (data as List)
          .map(
            (json) => ClanActividadPersonalModel.fromJson(
              json as Map<String, dynamic>,
            ),
          )
          .toList();
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudieron cargar las actividades personales.',
        code: error.code,
        cause: error,
      );
    }
  }

  Future<ClanActividadPersonalModel> createClanPersonal({
    required String jovenId,
    required String etapaId,
    required String nombre,
    required String descripcion,
  }) async {
    try {
      final data =
          await _client
              .from('clan_actividades_personales')
              .insert({
                'joven_id': jovenId,
                'etapa_id': etapaId,
                'nombre': nombre.trim(),
                'descripcion': descripcion.trim(),
              })
              .select()
              .single();
      return ClanActividadPersonalModel.fromJson(data);
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudo crear la actividad personal.',
        code: error.code,
        cause: error,
      );
    }
  }

  Future<void> deleteClanPersonal(String id) async {
    try {
      await _client.from('clan_actividades_personales').delete().eq('id', id);
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudo eliminar la actividad personal.',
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
