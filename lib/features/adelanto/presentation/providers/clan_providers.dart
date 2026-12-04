import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/enums.dart';
import '../../../../data/models/clan_actividad_personal_model.dart';
import '../../../../data/models/etapa_model.dart';
import '../../../../data/models/evidencia_model.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../evidencias/data/evidencia_repository.dart';
import '../../../evidencias/presentation/providers/evidencia_providers.dart';
import '../../domain/clan_progreso.dart';
import 'adelanto_providers.dart';

final clanEtapasProvider = FutureProvider<List<EtapaModel>>(
  (ref) => ref.watch(adelantoRepositoryProvider).getEtapas(RamaScout.clan),
);

final clanEvidenciasJovenProvider = FutureProvider<List<EvidenciaModel>>((
  ref,
) async {
  final profile = await ref.watch(currentProfileProvider.future);
  if (profile == null) return [];
  return ref.watch(evidenciaRepositoryProvider).getClanByJoven(profile.id);
});

final clanPersonalesJovenProvider =
    FutureProvider<List<ClanActividadPersonalModel>>((ref) async {
      final profile = await ref.watch(currentProfileProvider.future);
      if (profile == null) return [];
      return ref
          .watch(adelantoRepositoryProvider)
          .getClanPersonales(profile.id);
    });

final clanProgresoProvider = FutureProvider<List<ClanProgresoEtapa>>((
  ref,
) async {
  final etapas = await ref.watch(clanEtapasProvider.future);
  final actividades = await ref.watch(clanActividadesProvider.future);
  final personales = await ref.watch(clanPersonalesJovenProvider.future);
  final evidencias = await ref.watch(clanEvidenciasJovenProvider.future);

  return construirClanProgreso(
    etapas: etapas,
    actividades: actividades,
    personales: personales,
    evidencias: evidencias,
  );
});

class ClanEvidenciaController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> saveMany({
    required String jovenId,
    required String etapaId,
    String? actividadId,
    String? personalId,
    required List<EvidenciaUpload> uploads,
    required String descripcion,
    List<String> participantes = const [],
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(evidenciaRepositoryProvider)
          .saveClanMany(
            jovenId: jovenId,
            etapaId: etapaId,
            actividadId: actividadId,
            personalId: personalId,
            uploads: uploads,
            descripcion: descripcion,
            participantes: participantes,
          );
      _refresh();
    });
  }

  Future<void> delete(EvidenciaModel evidencia) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(evidenciaRepositoryProvider).delete(evidencia);
      _refresh();
    });
  }

  void _refresh() {
    ref.invalidate(clanEvidenciasJovenProvider);
    ref.invalidate(clanProgresoProvider);
    ref.invalidate(evidenciasJovenProvider);
  }
}

final clanEvidenciaControllerProvider =
    AsyncNotifierProvider<ClanEvidenciaController, void>(
      ClanEvidenciaController.new,
    );

class ClanPersonalController
    extends AsyncNotifier<ClanActividadPersonalModel?> {
  @override
  Future<ClanActividadPersonalModel?> build() async => null;

  Future<ClanActividadPersonalModel?> create({
    required String jovenId,
    required String etapaId,
    required String nombre,
    required String descripcion,
  }) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () => ref
          .read(adelantoRepositoryProvider)
          .createClanPersonal(
            jovenId: jovenId,
            etapaId: etapaId,
            nombre: nombre,
            descripcion: descripcion,
          ),
    );
    state = result;
    if (result.hasValue) {
      ref.invalidate(clanPersonalesJovenProvider);
      ref.invalidate(clanProgresoProvider);
    }
    return result.value;
  }

  Future<void> delete(String id) async {
    state = const AsyncLoading();
    try {
      await ref.read(adelantoRepositoryProvider).deleteClanPersonal(id);
      ref.invalidate(clanPersonalesJovenProvider);
      ref.invalidate(clanEvidenciasJovenProvider);
      ref.invalidate(clanProgresoProvider);
      state = const AsyncData(null);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }
}

final clanPersonalControllerProvider =
    AsyncNotifierProvider<ClanPersonalController, ClanActividadPersonalModel?>(
      ClanPersonalController.new,
    );
