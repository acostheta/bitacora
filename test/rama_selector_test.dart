import 'package:bitacora/core/constants/enums.dart';
import 'package:bitacora/features/adelanto/presentation/providers/rama_seleccionada_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('El selector cambia entre Manada, Tropa y Clan', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(ramaSeleccionadaProvider), RamaScout.tropa);

    container
        .read(ramaSeleccionadaProvider.notifier)
        .seleccionar(RamaScout.manada);
    expect(container.read(ramaSeleccionadaProvider), RamaScout.manada);

    container
        .read(ramaSeleccionadaProvider.notifier)
        .seleccionar(RamaScout.clan);
    expect(container.read(ramaSeleccionadaProvider), RamaScout.clan);

    container
        .read(ramaSeleccionadaProvider.notifier)
        .seleccionar(RamaScout.tropa);
    expect(container.read(ramaSeleccionadaProvider), RamaScout.tropa);
  });
}
