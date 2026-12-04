import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/supabase/supabase_providers.dart';
import '../../../../data/models/indicador_logro_model.dart';
import '../../../adelanto/presentation/providers/adelanto_providers.dart';
import '../../../adelanto/presentation/providers/rama_seleccionada_provider.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/logros_repository.dart';
import '../../domain/logros_progreso.dart';

final logrosRepositoryProvider = Provider<LogrosRepository>(
  (ref) => LogrosRepository(ref.watch(supabaseClientProvider)),
);

final indicadoresRamaProvider = FutureProvider<List<IndicadorLogroModel>>((
  ref,
) {
  final rama = ref.watch(ramaSeleccionadaProvider);
  return ref.watch(logrosRepositoryProvider).getIndicadores(rama);
});

final logrosJovenProvider = FutureProvider<Set<String>>((ref) async {
  final profile = await ref.watch(currentProfileProvider.future);
  if (profile == null) return {};
  return ref.watch(logrosRepositoryProvider).getCompletados(profile.id);
});

final logrosProgresoProvider = FutureProvider<List<LogroEtapaProgreso>>((
  ref,
) async {
  final etapas = await ref.watch(etapasRamaProvider.future);
  final indicadores = await ref.watch(indicadoresRamaProvider.future);
  final completados = await ref.watch(logrosJovenProvider.future);

  return construirLogrosProgreso(
    etapas: etapas,
    indicadores: indicadores,
    completados: completados,
  );
});

class LogroController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> setLogro({
    required String jovenId,
    required String indicadorId,
    required bool logrado,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(logrosRepositoryProvider);
      if (logrado) {
        await repository.marcar(jovenId: jovenId, indicadorId: indicadorId);
      } else {
        await repository.desmarcar(jovenId: jovenId, indicadorId: indicadorId);
      }
      ref.invalidate(logrosJovenProvider);
      ref.invalidate(logrosProgresoProvider);
    });
  }
}

final logroControllerProvider = AsyncNotifierProvider<LogroController, void>(
  LogroController.new,
);
