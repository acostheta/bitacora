import 'package:bitacora/core/constants/enums.dart';
import 'package:bitacora/data/models/etapa_model.dart';
import 'package:bitacora/data/models/indicador_logro_model.dart';
import 'package:bitacora/features/logros/domain/logros_progreso.dart';
import 'package:flutter_test/flutter_test.dart';

EtapaModel _etapa(String id, int orden) {
  return EtapaModel(
    id: id,
    rama: RamaScout.tropa,
    codigo: id,
    nombre: 'Etapa $id',
    orden: orden,
    esMaximaInsignia: false,
  );
}

IndicadorLogroModel _indicador({
  required String id,
  required String etapaId,
  required String area,
  required int areaOrden,
  required int orden,
}) {
  return IndicadorLogroModel(
    id: id,
    etapaId: etapaId,
    rama: RamaScout.tropa,
    area: area,
    areaOrden: areaOrden,
    orden: orden,
    descripcion: 'Indicador $id',
  );
}

void main() {
  test('Calcula logros por etapa y área, y detecta la etapa actual', () {
    final etapas = [_etapa('e1', 1), _etapa('e2', 2)];
    final indicadores = [
      _indicador(
        id: 'i1',
        etapaId: 'e1',
        area: 'Corporalidad',
        areaOrden: 1,
        orden: 1,
      ),
      _indicador(
        id: 'i2',
        etapaId: 'e1',
        area: 'Corporalidad',
        areaOrden: 1,
        orden: 2,
      ),
      _indicador(
        id: 'i3',
        etapaId: 'e1',
        area: 'Creatividad',
        areaOrden: 2,
        orden: 1,
      ),
      _indicador(
        id: 'i4',
        etapaId: 'e2',
        area: 'Corporalidad',
        areaOrden: 1,
        orden: 1,
      ),
    ];

    final progreso = construirLogrosProgreso(
      etapas: etapas,
      indicadores: indicadores,
      completados: {'i1', 'i3'},
    );

    expect(progreso, hasLength(2));
    expect(progreso[0].total, 3);
    expect(progreso[0].logrados, 2);
    expect(progreso[0].porcentaje, closeTo(0.666, 0.001));
    expect(progreso[0].completa, isFalse);
    expect(progreso[0].areas.first.area, 'Corporalidad');
    expect(progreso[0].areas.first.logrados, 1);
    expect(progreso[0].areas.last.area, 'Creatividad');
    expect(progreso[0].areas.last.porcentaje, 1);
    expect(etapaLogroActual(progreso)?.etapa.id, 'e1');
  });

  test('La etapa se completa al lograr todos sus indicadores', () {
    final etapas = [_etapa('e1', 1), _etapa('e2', 2)];
    final indicadores = [
      _indicador(
        id: 'i1',
        etapaId: 'e1',
        area: 'Corporalidad',
        areaOrden: 1,
        orden: 1,
      ),
      _indicador(
        id: 'i2',
        etapaId: 'e2',
        area: 'Corporalidad',
        areaOrden: 1,
        orden: 1,
      ),
    ];

    final progreso = construirLogrosProgreso(
      etapas: etapas,
      indicadores: indicadores,
      completados: {'i1'},
    );

    expect(progreso[0].completa, isTrue);
    expect(progreso[1].completa, isFalse);
    expect(etapaLogroActual(progreso)?.etapa.id, 'e2');
  });
}
