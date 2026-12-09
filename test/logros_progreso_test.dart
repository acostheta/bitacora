import 'package:bitacora/core/constants/enums.dart';
import 'package:bitacora/data/models/etapa_model.dart';
import 'package:bitacora/data/models/indicador_logro_model.dart';
import 'package:bitacora/data/models/logro_joven_model.dart';
import 'package:bitacora/features/logros/domain/logros_progreso.dart';
import 'package:flutter_test/flutter_test.dart';

EtapaModel _etapa(String id, int orden, int meta) {
  return EtapaModel(
    id: id,
    rama: RamaScout.tropa,
    codigo: id,
    nombre: 'Etapa $id',
    orden: orden,
    esMaximaInsignia: false,
    indicadoresRequeridos: meta,
  );
}

IndicadorLogroModel _indicador({
  required String id,
  required String area,
  required int areaOrden,
  required int orden,
}) {
  return IndicadorLogroModel(
    id: id,
    rama: RamaScout.tropa,
    area: area,
    areaOrden: areaOrden,
    orden: orden,
    descripcion: 'Indicador $id',
  );
}

LogroJovenModel _logro({
  required String id,
  required String indicadorId,
  required String etapaId,
  bool completado = false,
}) {
  return LogroJovenModel(
    id: id,
    jovenId: 'j1',
    indicadorId: indicadorId,
    etapaId: etapaId,
    fechaReal: completado ? DateTime(2026, 1, 1) : null,
  );
}

void main() {
  test('Calcula el progreso por meta de etapa y detecta la etapa actual', () {
    final etapas = [_etapa('e1', 1, 2), _etapa('e2', 2, 1)];
    final indicadores = [
      _indicador(id: 'i1', area: 'Corporalidad', areaOrden: 1, orden: 1),
      _indicador(id: 'i2', area: 'Corporalidad', areaOrden: 1, orden: 2),
      _indicador(id: 'i3', area: 'Creatividad', areaOrden: 2, orden: 1),
    ];
    final logros = [
      _logro(id: 'l1', indicadorId: 'i1', etapaId: 'e1', completado: true),
      _logro(id: 'l2', indicadorId: 'i2', etapaId: 'e1'),
      _logro(id: 'l3', indicadorId: 'i3', etapaId: 'e2', completado: true),
    ];

    final progreso = construirLogrosIndicadoresProgreso(
      etapas: etapas,
      indicadores: indicadores,
      logros: logros,
    );

    expect(progreso.etapas, hasLength(2));
    expect(progreso.etapas[0].meta, 2);
    expect(progreso.etapas[0].asignados, 2);
    expect(progreso.etapas[0].cumplidos, 1);
    expect(progreso.etapas[0].completa, isFalse);
    expect(progreso.etapas[0].porcentaje, closeTo(0.5, 0.001));

    expect(progreso.etapas[1].completa, isTrue);
    expect(progreso.etapaActual?.etapa.id, 'e1');
    expect(progreso.totalIndicadores, 3);
    expect(progreso.totalAsignados, 3);
    expect(progreso.totalCumplidos, 2);
    expect(progreso.porcentajeGlobal, closeTo(0.666, 0.001));
    expect(progreso.etapaMaxima?.etapa.id, 'e2');
    expect(progreso.totalRequeridosCamino, 3);
    expect(progreso.totalCumplidosCamino, 2);
    expect(progreso.restantesCamino, 1);
    expect(progreso.porcentajeCamino, closeTo(0.666, 0.001));
    expect(progreso.areas, ['Corporalidad', 'Creatividad']);
  });

  test('Una etapa completa deja como actual a la siguiente incompleta', () {
    final etapas = [_etapa('e1', 1, 2), _etapa('e2', 2, 2)];
    final indicadores = [
      _indicador(id: 'i1', area: 'Corporalidad', areaOrden: 1, orden: 1),
      _indicador(id: 'i2', area: 'Corporalidad', areaOrden: 1, orden: 2),
      _indicador(id: 'i3', area: 'Creatividad', areaOrden: 2, orden: 1),
      _indicador(id: 'i4', area: 'Creatividad', areaOrden: 2, orden: 2),
    ];
    final logros = [
      _logro(id: 'l1', indicadorId: 'i1', etapaId: 'e1', completado: true),
      _logro(id: 'l2', indicadorId: 'i2', etapaId: 'e1', completado: true),
      _logro(id: 'l3', indicadorId: 'i3', etapaId: 'e2', completado: true),
    ];

    final progreso = construirLogrosIndicadoresProgreso(
      etapas: etapas,
      indicadores: indicadores,
      logros: logros,
    );

    expect(progreso.etapas[0].completa, isTrue);
    expect(progreso.etapas[1].completa, isFalse);
    expect(progreso.etapaActual?.etapa.id, 'e2');
    expect(progreso.totalAsignados, 3);
    expect(progreso.totalCumplidos, 3);
    expect(progreso.porcentajeGlobal, closeTo(0.75, 0.001));
  });
}
