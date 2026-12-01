import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/supabase/supabase_providers.dart';
import '../../../../data/models/clan_actividad_model.dart';
import '../../../../data/models/etapa_model.dart';
import '../../../../data/models/evidencia_model.dart';
import '../../../../data/models/prueba_model.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/adelanto_repository.dart';
import '../../domain/progreso.dart';
import 'rama_seleccionada_provider.dart';

final adelantoRepositoryProvider = Provider<AdelantoRepository>(
  (ref) => AdelantoRepository(ref.watch(supabaseClientProvider)),
);

final etapasRamaProvider = FutureProvider<List<EtapaModel>>((ref) {
  final rama = ref.watch(ramaSeleccionadaProvider);
  return ref.watch(adelantoRepositoryProvider).getEtapas(rama);
});

final pruebasRamaProvider = FutureProvider<List<PruebaModel>>((ref) {
  final rama = ref.watch(ramaSeleccionadaProvider);
  return ref.watch(adelantoRepositoryProvider).getPruebas(rama);
});

final evidenciasJovenProvider = FutureProvider<List<EvidenciaModel>>((
  ref,
) async {
  final profile = await ref.watch(currentProfileProvider.future);
  if (profile == null) return [];
  return ref.watch(adelantoRepositoryProvider).getEvidenciasJoven(profile.id);
});

final clanActividadesProvider = FutureProvider<List<ClanActividadModel>>(
  (ref) => ref.watch(adelantoRepositoryProvider).getClanActividades(),
);

final pruebaByIdProvider = FutureProvider.family<PruebaModel?, String>(
  (ref, id) => ref.watch(adelantoRepositoryProvider).getPruebaById(id),
);

final progresoRamaProvider = FutureProvider<List<ProgresoEtapa>>((ref) async {
  final etapas = await ref.watch(etapasRamaProvider.future);
  final pruebas = await ref.watch(pruebasRamaProvider.future);
  final evidencias = await ref.watch(evidenciasJovenProvider.future);

  final completadas =
      evidencias
          .map((evidencia) => evidencia.pruebaId)
          .whereType<String>()
          .toSet();
  return construirProgreso(
    etapas: etapas,
    pruebas: pruebas,
    completadas: completadas,
  );
});
