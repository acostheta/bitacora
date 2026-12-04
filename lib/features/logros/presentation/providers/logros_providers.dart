import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/supabase/supabase_providers.dart';
import '../../../../data/models/clan_meta_model.dart';
import '../../../../data/models/indicador_logro_model.dart';
import '../../../../data/models/logro_joven_model.dart';
import '../../../adelanto/presentation/providers/adelanto_providers.dart';
import '../../../adelanto/presentation/providers/clan_providers.dart';
import '../../../adelanto/presentation/providers/rama_seleccionada_provider.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/clan_metas_repository.dart';
import '../../data/logros_repository.dart';
import '../../domain/logros_cupos.dart';
import '../../domain/logros_progreso.dart';

final logrosRepositoryProvider = Provider<LogrosRepository>(
  (ref) => LogrosRepository(ref.watch(supabaseClientProvider)),
);

final clanMetasRepositoryProvider = Provider<ClanMetasRepository>(
  (ref) => ClanMetasRepository(ref.watch(supabaseClientProvider)),
);

final indicadoresRamaProvider = FutureProvider<List<IndicadorLogroModel>>((
  ref,
) {
  final rama = ref.watch(ramaSeleccionadaProvider);
  return ref.watch(logrosRepositoryProvider).getIndicadores(rama);
});

final logrosJovenProvider = FutureProvider<List<LogroJovenModel>>((ref) async {
  final profile = await ref.watch(currentProfileProvider.future);
  if (profile == null) return [];
  return ref.watch(logrosRepositoryProvider).getLogros(profile.id);
});

final clanMetasJovenProvider = FutureProvider<List<ClanMetaModel>>((ref) async {
  final profile = await ref.watch(currentProfileProvider.future);
  if (profile == null || profile.rama?.dbValue != 'clan') return [];
  return ref.watch(clanMetasRepositoryProvider).getMetas(profile.id);
});

final logrosCuposProgresoProvider = FutureProvider<List<LogroCupoEtapa>>((
  ref,
) async {
  final rama = ref.watch(ramaSeleccionadaProvider);
  if (rama == RamaScout.comunidad) return [];

  final etapas = await ref.watch(etapasRamaProvider.future);
  final evidencias = await ref.watch(evidenciasJovenProvider.future);

  if (rama == RamaScout.clan) {
    final actividades = await ref.watch(clanActividadesProvider.future);
    final personales = await ref.watch(clanPersonalesJovenProvider.future);
    return construirCuposClan(
      etapas: etapas,
      actividades: actividades,
      personales: personales,
      evidencias: evidencias,
    );
  }

  final pruebas = await ref.watch(pruebasRamaProvider.future);
  return construirCuposPruebas(
    etapas: etapas,
    pruebas: pruebas,
    evidencias: evidencias,
  );
});

final logrosProgresoProvider = FutureProvider<List<LogroEtapaProgreso>>((
  ref,
) async {
  final etapas = await ref.watch(etapasRamaProvider.future);
  final indicadores = await ref.watch(indicadoresRamaProvider.future);
  final logros = await ref.watch(logrosJovenProvider.future);

  final completados = <String>{
    for (final logro in logros)
      if (logro.fechaReal != null) logro.indicadorId,
  };

  return construirLogrosProgreso(
    etapas: etapas,
    indicadores: indicadores,
    completados: completados,
  );
});

class LogroController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> saveMeta({
    required String jovenId,
    required String indicadorId,
    DateTime? fechaMeta,
    DateTime? fechaReal,
    String? nota,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(logrosRepositoryProvider)
          .saveMeta(
            jovenId: jovenId,
            indicadorId: indicadorId,
            fechaMeta: fechaMeta,
            fechaReal: fechaReal,
            nota: nota,
          );
      ref.invalidate(logrosJovenProvider);
      ref.invalidate(logrosProgresoProvider);
    });
  }
}

final logroControllerProvider = AsyncNotifierProvider<LogroController, void>(
  LogroController.new,
);

class ClanMetaController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> saveMeta({
    String? id,
    required String jovenId,
    required String etapaId,
    String? actividadId,
    String? personalId,
    DateTime? fechaMeta,
    DateTime? fechaReal,
    String? nota,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(clanMetasRepositoryProvider)
          .saveMeta(
            id: id,
            jovenId: jovenId,
            etapaId: etapaId,
            actividadId: actividadId,
            personalId: personalId,
            fechaMeta: fechaMeta,
            fechaReal: fechaReal,
            nota: nota,
          );
      ref.invalidate(clanMetasJovenProvider);
    });
  }
}

final clanMetaControllerProvider =
    AsyncNotifierProvider<ClanMetaController, void>(ClanMetaController.new);
