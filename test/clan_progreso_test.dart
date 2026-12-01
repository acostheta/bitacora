import 'package:bitacora/core/constants/enums.dart';
import 'package:bitacora/data/models/clan_actividad_model.dart';
import 'package:bitacora/data/models/clan_actividad_personal_model.dart';
import 'package:bitacora/data/models/etapa_model.dart';
import 'package:bitacora/data/models/evidencia_model.dart';
import 'package:bitacora/features/adelanto/domain/clan_progreso.dart';
import 'package:flutter_test/flutter_test.dart';

EtapaModel _etapa({
  required String id,
  required int orden,
  int basicos = 0,
  int opcionales = 0,
  int personales = 0,
}) {
  return EtapaModel(
    id: id,
    rama: RamaScout.clan,
    codigo: id,
    nombre: 'Etapa $id',
    orden: orden,
    esMaximaInsignia: false,
    basicosRequeridos: basicos,
    opcionalesRequeridos: opcionales,
    personalesRequeridos: personales,
  );
}

ClanActividadModel _actividad({
  required String id,
  required TipoPrueba tipo,
  required int orden,
}) {
  return ClanActividadModel(
    id: id,
    area: 'Área',
    areaOrden: 1,
    subarea: 'Subárea',
    subareaOrden: 1,
    nombre: 'Actividad $id',
    descripcion: 'Descripción $id',
    tipo: tipo,
    orden: orden,
  );
}

EvidenciaModel _evidencia({
  required String id,
  required String etapaId,
  String? actividadId,
  String? personalId,
}) {
  return EvidenciaModel(
    id: id,
    jovenId: 'joven',
    clanEtapaId: etapaId,
    clanActividadId: actividadId,
    clanPersonalId: personalId,
    mediaPath: '$id.jpg',
    mediaTipo: TipoMedia.foto,
    descripcion: 'Evidencia $id',
  );
}

void main() {
  test('Construye el progreso de Clan por etapa y cuenta personales', () {
    final etapas = [
      _etapa(id: 'precursor', orden: 1, basicos: 2, opcionales: 1),
      _etapa(
        id: 'expedicionario',
        orden: 2,
        basicos: 1,
        opcionales: 1,
        personales: 1,
      ),
    ];

    final actividades = [
      _actividad(id: 'a1', tipo: TipoPrueba.basico, orden: 1),
      _actividad(id: 'a2', tipo: TipoPrueba.basico, orden: 2),
      _actividad(id: 'a3', tipo: TipoPrueba.basico, orden: 3),
      _actividad(id: 'a4', tipo: TipoPrueba.opcional, orden: 4),
      _actividad(id: 'a5', tipo: TipoPrueba.opcional, orden: 5),
    ];

    final personales = [
      const ClanActividadPersonalModel(
        id: 'p1',
        jovenId: 'joven',
        etapaId: 'expedicionario',
        nombre: 'Mi proyecto',
        descripcion: 'Descripción',
      ),
    ];

    final evidencias = [
      _evidencia(id: 'e1', etapaId: 'precursor', actividadId: 'a1'),
      _evidencia(id: 'e2', etapaId: 'precursor', actividadId: 'a2'),
      _evidencia(id: 'e3', etapaId: 'precursor', actividadId: 'a4'),
      _evidencia(id: 'e4', etapaId: 'expedicionario', actividadId: 'a3'),
      _evidencia(id: 'e5', etapaId: 'expedicionario', actividadId: 'a5'),
      _evidencia(id: 'e6', etapaId: 'expedicionario', personalId: 'p1'),
    ];

    final progreso = construirClanProgreso(
      etapas: etapas,
      actividades: actividades,
      personales: personales,
      evidencias: evidencias,
    );

    expect(progreso, hasLength(2));
    expect(progreso[0].basicosCompletados, 2);
    expect(progreso[0].opcionalesCompletados, 1);
    expect(progreso[0].personalesCompletados, 0);
    expect(progreso[0].completa, isTrue);
    expect(progreso[0].porcentaje, 1);

    expect(progreso[1].basicosCompletados, 1);
    expect(progreso[1].opcionalesCompletados, 1);
    expect(progreso[1].personalesCompletados, 1);
    expect(progreso[1].completa, isTrue);
  });

  test(
    'No cuenta dos veces la misma actividad y separa evidencias por etapa',
    () {
      final etapas = [
        _etapa(id: 'precursor', orden: 1, basicos: 2, opcionales: 0),
        _etapa(id: 'expedicionario', orden: 2, basicos: 1, opcionales: 0),
      ];

      final actividades = [
        _actividad(id: 'a1', tipo: TipoPrueba.basico, orden: 1),
        _actividad(id: 'a2', tipo: TipoPrueba.basico, orden: 2),
      ];

      final evidencias = [
        _evidencia(id: 'e1', etapaId: 'precursor', actividadId: 'a1'),
        _evidencia(id: 'e2', etapaId: 'precursor', actividadId: 'a1'),
        _evidencia(id: 'e3', etapaId: 'expedicionario', actividadId: 'a2'),
      ];

      final progreso = construirClanProgreso(
        etapas: etapas,
        actividades: actividades,
        personales: const [],
        evidencias: evidencias,
      );

      expect(progreso[0].basicosCompletados, 1);
      expect(progreso[0].completa, isFalse);
      expect(progreso[1].basicosCompletados, 1);
      expect(progreso[1].completa, isTrue);
      expect(etapaClanActual(progreso)?.etapa.id, 'precursor');
    },
  );
}
