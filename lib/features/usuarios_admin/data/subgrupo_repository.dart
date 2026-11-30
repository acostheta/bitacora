import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/models/subgrupo_model.dart';

class SubgrupoRepository {
  SubgrupoRepository(this._client);

  final SupabaseClient _client;

  Future<SubgrupoModel?> getById(String id) async {
    final data =
        await _client.from('subgrupos').select().eq('id', id).maybeSingle();
    return data == null ? null : SubgrupoModel.fromJson(data);
  }
}
