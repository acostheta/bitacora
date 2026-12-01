import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/enums.dart';

class RamaSeleccionadaNotifier extends Notifier<RamaScout> {
  @override
  RamaScout build() => RamaScout.tropa;

  void seleccionar(RamaScout rama) => state = rama;
}

final ramaSeleccionadaProvider =
    NotifierProvider<RamaSeleccionadaNotifier, RamaScout>(
      RamaSeleccionadaNotifier.new,
    );
