import 'package:bitacora/core/constants/enums.dart';
import 'package:bitacora/data/models/clan_actividad_model.dart';
import 'package:bitacora/data/models/clan_actividad_personal_model.dart';
import 'package:bitacora/data/models/etapa_model.dart';
import 'package:bitacora/data/models/evidencia_model.dart';
import 'package:bitacora/data/models/prueba_model.dart';
import 'package:bitacora/features/logros/domain/logros_cupos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Los cupos de pruebas se llenan con las pruebas completadas', () {
    final etapa = EtapaModel(
      id: 'e1',
      rama: RamaScout.tropa,
      codigo: 'tropa_prueba',
      nombre: 'Prueba',
      orden: 1,
      esMaximaInsignia: false,
    );

    final pruebas = [
      PruebaModel(
        id: 'b1',
        etapaId: 'e1',
        grupo: 'Grupo A',
        nombre: 'Básica 1',
        descripcion: '...',
        tipo: TipoPrueba.basico,
        orden: 1,
        grupoOrden: 1,
        grupoMinimo: 2,
      ),
      PruebaModel(
        id: 'b2',
        etapaId: 'e1',
        grupo: 'Grupo A',
        nombre: 'Básica 2',
        descripcion: '...',
        tipo: TipoPrueba.basico,
        orden: 2,
        grupoOrden: 1,
        grupoMinimo: 2,
      ),
      ...List.generate(
        3,
        (index) => PruebaModel(
          id: 'o$index',
          etapaId: 'e1',
          grupo: 'Grupo A',
          nombre: 'Opcional ${index + 1}',
          descripcion: '...',
          tipo: TipoPrueba.opcional,
          orden: index + 3,
          grupoOrden: 1,
          grupoMinimo: 2,
        ),
      ),
    ];

    final evidencias = [
      _evidenciaPrueba('ev1', 'b1'),
      _evidenciaPrueba('ev2', 'o0'),
    ];

    final etapaCupos =
        construirCuposPruebas(
          etapas: [etapa],
          pruebas: pruebas,
          evidencias: evidencias,
        ).single;

    final grupo = etapaCupos.grupos.single;
    expect(grupo.requeridos, 4);
    expect(grupo.completados, 2);
    expect(grupo.cupos.length, 4);
    expect(grupo.cupos.where((cupo) => !cupo.completado).length, 2);
    expect(etapaCupos.completa, isFalse);

    final conTodas =
        construirCuposPruebas(
          etapas: [etapa],
          pruebas: pruebas,
          evidencias: [
            _evidenciaPrueba('ev1', 'b1'),
            _evidenciaPrueba('ev2', 'b2'),
            _evidenciaPrueba('ev3', 'o0'),
            _evidenciaPrueba('ev4', 'o1'),
            _evidenciaPrueba('ev5', 'o2'),
          ],
        ).single;

    expect(conTodas.completa, isTrue);
    final grupoTodas = conTodas.grupos.single;
    expect(grupoTodas.completados, 4);
    expect(grupoTodas.cupos.where((cupo) => cupo.adicional).length, 1);
    expect(
      grupoTodas.cupos.singleWhere((cupo) => cupo.adicional).titulo,
      'Opcional 3',
    );
  });

  test('Los cupos de Clan se llenan con actividades y personales', () {
    final etapa = EtapaModel(
      id: 'clan1',
      rama: RamaScout.clan,
      codigo: 'clan_etapa_1',
      nombre: 'Etapa 1',
      orden: 1,
      esMaximaInsignia: false,
      basicosRequeridos: 1,
      opcionalesRequeridos: 1,
      personalesRequeridos: 1,
    );

    final actividades = [
      ClanActividadModel(
        id: 'a1',
        area: 'Corporalidad',
        areaOrden: 1,
        subarea: 'Salud',
        subareaOrden: 1,
        nombre: 'Actividad básica 1',
        descripcion: '...',
        tipo: TipoPrueba.basico,
        orden: 1,
      ),
      ClanActividadModel(
        id: 'a2',
        area: 'Corporalidad',
        areaOrden: 1,
        subarea: 'Salud',
        subareaOrden: 1,
        nombre: 'Actividad básica 2',
        descripcion: '...',
        tipo: TipoPrueba.basico,
        orden: 2,
      ),
      ClanActividadModel(
        id: 'a3',
        area: 'Creatividad',
        areaOrden: 2,
        subarea: 'Expresión',
        subareaOrden: 1,
        nombre: 'Actividad opcional',
        descripcion: '...',
        tipo: TipoPrueba.opcional,
        orden: 1,
      ),
    ];

    final personales = [
      ClanActividadPersonalModel(
        id: 'p1',
        jovenId: 'j1',
        etapaId: 'clan1',
        nombre: 'Mi actividad personal',
        descripcion: '...',
      ),
    ];

    final evidencias = [
      _evidenciaClan('ev1', actividadId: 'a1'),
      _evidenciaClan('ev2', actividadId: 'a2'),
      _evidenciaClan('ev3', actividadId: 'a3'),
      _evidenciaClan('ev4', personalId: 'p1'),
    ];

    final etapaCupos =
        construirCuposClan(
          etapas: [etapa],
          actividades: actividades,
          personales: personales,
          evidencias: evidencias,
        ).single;

    expect(etapaCupos.completa, isTrue);
    expect(etapaCupos.grupos.length, 3);

    final basicas = etapaCupos.grupos.firstWhere(
      (grupo) => grupo.nombre == 'Básicas',
    );
    expect(basicas.completados, 1);
    expect(basicas.cupos.length, 2);
    expect(basicas.cupos.where((cupo) => cupo.adicional).length, 1);

    final opcionales = etapaCupos.grupos.firstWhere(
      (grupo) => grupo.nombre == 'Opcionales',
    );
    expect(opcionales.completados, 1);

    final personalesGrupo = etapaCupos.grupos.firstWhere(
      (grupo) => grupo.nombre == 'Personales',
    );
    expect(personalesGrupo.completados, 1);
    expect(personalesGrupo.cupos.single.titulo, 'Mi actividad personal');
  });
}

EvidenciaModel _evidenciaPrueba(String id, String pruebaId) {
  return EvidenciaModel(
    id: id,
    jovenId: 'j1',
    pruebaId: pruebaId,
    mediaPath: 'test/$id.jpg',
    mediaTipo: TipoMedia.foto,
    descripcion: '...',
    createdAt: DateTime(2026, 1, 1),
  );
}

EvidenciaModel _evidenciaClan(
  String id, {
  String? actividadId,
  String? personalId,
}) {
  return EvidenciaModel(
    id: id,
    jovenId: 'j1',
    clanEtapaId: 'clan1',
    clanActividadId: actividadId,
    clanPersonalId: personalId,
    mediaPath: 'test/$id.jpg',
    mediaTipo: TipoMedia.foto,
    descripcion: '...',
    createdAt: DateTime(2026, 1, 1),
  );
}
