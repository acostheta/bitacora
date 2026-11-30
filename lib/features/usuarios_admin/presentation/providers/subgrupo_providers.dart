import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/supabase/supabase_providers.dart';
import '../../../../data/models/subgrupo_model.dart';
import '../../data/subgrupo_repository.dart';

final subgrupoRepositoryProvider = Provider<SubgrupoRepository>(
  (ref) => SubgrupoRepository(ref.watch(supabaseClientProvider)),
);

final subgrupoByIdProvider = FutureProvider.family<SubgrupoModel?, String>((
  ref,
  id,
) async {
  return ref.watch(subgrupoRepositoryProvider).getById(id);
});
