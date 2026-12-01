import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/enums.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class RamaSeleccionadaNotifier extends Notifier<RamaScout> {
  @override
  RamaScout build() {
    final profile = ref.watch(currentProfileProvider).value;
    final rama = profile?.rama;
    if (profile?.rol == RolUsuario.joven && rama != null) {
      return rama;
    }
    return RamaScout.tropa;
  }

  void seleccionar(RamaScout rama) => state = rama;
}

final ramaSeleccionadaProvider =
    NotifierProvider<RamaSeleccionadaNotifier, RamaScout>(
      RamaSeleccionadaNotifier.new,
    );
