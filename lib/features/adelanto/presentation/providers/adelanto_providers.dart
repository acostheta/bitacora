import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/supabase/supabase_providers.dart';
import '../../../../data/models/etapa_model.dart';
import '../../../../data/models/evidencia_model.dart';
import '../../../../data/models/prueba_model.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/adelanto_repository.dart';
import '../../domain/progreso.dart';

final adelantoRepositoryProvider = Provider<AdelantoRepository>(
  (ref) => AdelantoRepository(ref.watch(supabaseClientProvider)),
);

final etapasTropaProvider = FutureProvider<List<EtapaModel>>(
  (ref) => ref.watch(adelantoRepositoryProvider).getEtapasTropa(),
);

final pruebasTropaProvider = FutureProvider<List<PruebaModel>>(
  (ref) => ref.watch(adelantoRepositoryProvider).getPruebasTropa(),
);

final evidenciasJovenProvider = FutureProvider<List<EvidenciaModel>>((
  ref,
) async {
  final profile = await ref.watch(currentProfileProvider.future);
  if (profile == null) return [];
  return ref.watch(adelantoRepositoryProvider).getEvidenciasJoven(profile.id);
});

final pruebaByIdProvider = FutureProvider.family<PruebaModel?, String>(
  (ref, id) => ref.watch(adelantoRepositoryProvider).getPruebaById(id),
);

final progresoTropaProvider = FutureProvider<List<ProgresoEtapa>>((ref) async {
  final etapas = await ref.watch(etapasTropaProvider.future);
  final pruebas = await ref.watch(pruebasTropaProvider.future);
  final evidencias = await ref.watch(evidenciasJovenProvider.future);

  final completadas = evidencias.map((evidencia) => evidencia.pruebaId).toSet();
  return construirProgreso(
    etapas: etapas,
    pruebas: pruebas,
    completadas: completadas,
  );
});
