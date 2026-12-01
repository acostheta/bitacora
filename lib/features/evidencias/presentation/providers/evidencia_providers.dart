import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/supabase/supabase_providers.dart';
import '../../../../data/models/evidencia_model.dart';
import '../../../adelanto/presentation/providers/adelanto_providers.dart';
import '../../data/evidencia_repository.dart';

final evidenciaRepositoryProvider = Provider<EvidenciaRepository>(
  (ref) => EvidenciaRepository(ref.watch(supabaseClientProvider)),
);

typedef EvidenciaPruebaArgs = ({String jovenId, String pruebaId});

final evidenciaPorPruebaProvider =
    FutureProvider.family<EvidenciaModel?, EvidenciaPruebaArgs>(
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

  Future<void> save({
    required String jovenId,
    required String pruebaId,
    required XFile media,
    required TipoMedia tipo,
    required String descripcion,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(evidenciaRepositoryProvider)
          .save(
            jovenId: jovenId,
            pruebaId: pruebaId,
            media: media,
            tipo: tipo,
            descripcion: descripcion,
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
    ref.invalidate(progresoTropaProvider);
  }
}

final evidenciaControllerProvider =
    AsyncNotifierProvider<EvidenciaController, void>(EvidenciaController.new);

Future<Uint8List> readMediaBytes(XFile file) => file.readAsBytes();
