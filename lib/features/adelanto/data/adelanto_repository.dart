import 'dart:async';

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

  static const _timeout = Duration(seconds: 15);

  Future<List<EtapaModel>> getEtapas(RamaScout rama) {
    return _guard(() async {
      final data = await _client
          .from('etapas')
          .select()
          .eq('rama', rama.dbValue)
          .order('orden');
      return (data as List)
          .map((json) => EtapaModel.fromJson(json as Map<String, dynamic>))
          .toList();
    }, 'No se pudieron cargar las etapas.');
  }

  Future<List<PruebaModel>> getPruebas(RamaScout rama) {
    return _guard(() async {
      final data = await _client
          .from('pruebas')
          .select('*, etapas!inner(rama)')
          .eq('etapas.rama', rama.dbValue)
          .order('orden');
      return (data as List)
          .map((json) => PruebaModel.fromJson(json as Map<String, dynamic>))
          .toList();
    }, 'No se pudieron cargar las pruebas.');
  }

  Future<List<ClanActividadModel>> getClanActividades() {
    return _guard(() async {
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
    }, 'No se pudo cargar el catálogo de Clan.');
  }

  Future<List<ClanActividadPersonalModel>> getClanPersonales(String jovenId) {
    return _guard(() async {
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
    }, 'No se pudieron cargar las actividades personales.');
  }

  Future<ClanActividadPersonalModel> createClanPersonal({
    required String jovenId,
    required String etapaId,
    required String nombre,
    required String descripcion,
  }) {
    return _guard(() async {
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
    }, 'No se pudo crear la actividad personal.');
  }

  Future<void> deleteClanPersonal(String id) {
    return _guard(
      () => _client.from('clan_actividades_personales').delete().eq('id', id),
      'No se pudo eliminar la actividad personal.',
    );
  }

  Future<PruebaModel?> getPruebaById(String id) {
    return _guard(() async {
      final data =
          await _client.from('pruebas').select().eq('id', id).maybeSingle();
      return data == null ? null : PruebaModel.fromJson(data);
    }, 'No se pudo cargar la prueba.');
  }

  Future<List<EvidenciaModel>> getEvidenciasJoven(String jovenId) {
    return _guard(() async {
      final propias = await _client
          .from('evidencias')
          .select()
          .eq('joven_id', jovenId);

      final etiquetas = await _client
          .from('evidencia_participantes')
          .select('evidencia_id')
          .eq('joven_id', jovenId);

      final ids =
          (etiquetas as List)
              .map((json) => json['evidencia_id'] as String)
              .toList();

      final compartidas =
          ids.isEmpty
              ? const <Map<String, dynamic>>[]
              : (await _client
                      .from('evidencias')
                      .select()
                      .inFilter('id', ids)
                      .isFilter('clan_personal_id', null))
                  as List;

      final porId = <String, EvidenciaModel>{};
      for (final json in propias as List) {
        final evidencia = EvidenciaModel.fromJson(json as Map<String, dynamic>);
        porId[evidencia.id] = evidencia;
      }
      for (final json in compartidas) {
        final evidencia = EvidenciaModel.fromJson(json as Map<String, dynamic>);
        porId[evidencia.id] = evidencia;
      }

      final lista =
          porId.values.toList()..sort((a, b) {
            final fechaA =
                a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final fechaB =
                b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return fechaA.compareTo(fechaB);
          });
      return lista;
    }, 'No se pudieron cargar las evidencias.');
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
