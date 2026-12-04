import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';
import '../../../data/models/unidad_registro_model.dart';

class RegistroRepository {
  RegistroRepository(this._client);

  final SupabaseClient _client;

  static const _timeout = Duration(seconds: 15);

  Future<List<UnidadRegistroModel>> getUnidades() async {
    try {
      final data = await _client
          .rpc('unidades_registro')
          .timeout(_timeout);
      return UnidadRegistroModel.fromRows(data as List);
    } on TimeoutException {
      throw const AppException(
        'La conexión tardó demasiado. Revisá tu internet e intentá de nuevo.',
      );
    } on PostgrestException {
      throw const AppException(
        'No pudimos cargar las unidades disponibles.',
      );
    }
  }
}
