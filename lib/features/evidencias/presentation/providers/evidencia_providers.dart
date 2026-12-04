import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/supabase/supabase_providers.dart';
import '../../../../data/models/evidencia_model.dart';
import '../../../../data/models/miembro_etiquetable_model.dart';
import '../../../adelanto/presentation/providers/adelanto_providers.dart';
import '../../data/evidencia_repository.dart';

final evidenciaRepositoryProvider = Provider<EvidenciaRepository>(
  (ref) => EvidenciaRepository(ref.watch(supabaseClientProvider)),
);

final miembrosEtiquetablesProvider =
    FutureProvider<List<MiembroEtiquetableModel>>(
      (ref) => ref.watch(evidenciaRepositoryProvider).getMiembrosEtiquetables(),
    );

typedef EvidenciaPruebaArgs = ({String jovenId, String pruebaId});

final evidenciaPorPruebaProvider =
    FutureProvider.family<List<EvidenciaModel>, EvidenciaPruebaArgs>(
      (ref, args) => ref
          .watch(evidenciaRepositoryProvider)
          .getByPrueba(jovenId: args.jovenId, pruebaId: args.pruebaId),
    );

final evidenciaByIdProvider = FutureProvider.family<EvidenciaModel?, String>(
  (ref, id) => ref.watch(evidenciaRepositoryProvider).getById(id),
);

final signedMediaUrlProvider = FutureProvider.family<String, String>(
  (ref, mediaPath) =>
      ref.watch(evidenciaRepositoryProvider).signedUrl(mediaPath),
);

class EvidenciaController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> saveMany({
    required String jovenId,
    required String pruebaId,
    required List<EvidenciaUpload> uploads,
    required String descripcion,
    List<String> participantes = const [],
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(evidenciaRepositoryProvider)
          .saveMany(
            jovenId: jovenId,
            pruebaId: pruebaId,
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
    ref.invalidate(evidenciasJovenProvider);
    ref.invalidate(evidenciaPorPruebaProvider);
    ref.invalidate(evidenciaByIdProvider);
    ref.invalidate(progresoRamaProvider);
  }
}

final evidenciaControllerProvider =
    AsyncNotifierProvider<EvidenciaController, void>(EvidenciaController.new);
