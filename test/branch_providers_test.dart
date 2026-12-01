import 'package:bitacora/core/constants/enums.dart';
import 'package:bitacora/data/models/clan_actividad_model.dart';
import 'package:bitacora/data/models/clan_actividad_personal_model.dart';
import 'package:bitacora/data/models/etapa_model.dart';
import 'package:bitacora/data/models/evidencia_model.dart';
import 'package:bitacora/data/models/prueba_model.dart';
import 'package:bitacora/features/adelanto/data/adelanto_repository.dart';
import 'package:bitacora/features/adelanto/presentation/providers/adelanto_providers.dart';
import 'package:bitacora/features/adelanto/presentation/providers/rama_seleccionada_provider.dart';
import 'package:bitacora/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAdelantoRepository implements AdelantoRepository {
  @override
  Future<List<EtapaModel>> getEtapas(RamaScout rama) async {
    return [
      EtapaModel(
        id: 'etapa_${rama.name}',
        rama: rama,
        codigo: '${rama.name}_1',
        nombre: 'Etapa ${rama.label}',
        orden: 1,
        esMaximaInsignia: false,
      ),
    ];
  }

  @override
  Future<List<PruebaModel>> getPruebas(RamaScout rama) async {
    return [
      PruebaModel(
        id: 'prueba_${rama.name}',
        etapaId: 'etapa_${rama.name}',
        grupo: 'Grupo',
        nombre: 'Prueba ${rama.label}',
        descripcion: '...',
        tipo: TipoPrueba.basico,
        orden: 1,
        grupoOrden: 1,
      ),
    ];
  }

  @override
  Future<PruebaModel?> getPruebaById(String id) async => null;

  @override
  Future<List<EvidenciaModel>> getEvidenciasJoven(String jovenId) async => [];

  @override
  Future<List<ClanActividadModel>> getClanActividades() async => [];

  @override
  Future<List<ClanActividadPersonalModel>> getClanPersonales(
    String jovenId,
  ) async => [];

  @override
  Future<ClanActividadPersonalModel> createClanPersonal({
    required String jovenId,
    required String etapaId,
    required String nombre,
    required String descripcion,
  }) async {
    return ClanActividadPersonalModel(
      id: 'personal',
      jovenId: jovenId,
      etapaId: etapaId,
      nombre: nombre,
      descripcion: descripcion,
    );
  }

  @override
  Future<void> deleteClanPersonal(String id) async {}
}

void main() {
  test(
    'Los providers cambian el catálogo según la rama seleccionada',
    () async {
      final container = ProviderContainer(
        overrides: [
          adelantoRepositoryProvider.overrideWithValue(
            _FakeAdelantoRepository(),
          ),
          currentProfileProvider.overrideWith((ref) async => null),
        ],
      );
      addTearDown(container.dispose);

      final tropaEtapas = await container.read(etapasRamaProvider.future);
      final tropaPruebas = await container.read(pruebasRamaProvider.future);
      expect(tropaEtapas.single.nombre, 'Etapa Tropa');
      expect(tropaPruebas.single.nombre, 'Prueba Tropa');

      container
          .read(ramaSeleccionadaProvider.notifier)
          .seleccionar(RamaScout.manada);

      final manadaEtapas = await container.read(etapasRamaProvider.future);
      final manadaPruebas = await container.read(pruebasRamaProvider.future);
      expect(manadaEtapas.single.nombre, 'Etapa Manada');
      expect(manadaPruebas.single.nombre, 'Prueba Manada');
    },
  );
}
