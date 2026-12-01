import 'package:bitacora/core/constants/enums.dart';
import 'package:bitacora/data/models/etapa_model.dart';
import 'package:bitacora/data/models/prueba_model.dart';
import 'package:bitacora/features/adelanto/domain/progreso.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Construye progreso por grupo y etapa', () {
    final etapa = EtapaModel(
      id: 'e1',
      rama: RamaScout.tropa,
      codigo: 'tropa_aventurero',
      nombre: 'Aventurero',
      orden: 1,
      esMaximaInsignia: false,
    );

    final pruebas = [
      PruebaModel(
        id: 'p1',
        etapaId: 'e1',
        grupo: 'Grupo A',
        nombre: 'Básica 1',
        descripcion: '...',
        tipo: TipoPrueba.basico,
        orden: 1,
        grupoOrden: 1,
      ),
      PruebaModel(
        id: 'p2',
        etapaId: 'e1',
        grupo: 'Grupo A',
        nombre: 'Básica 2',
        descripcion: '...',
        tipo: TipoPrueba.basico,
        orden: 2,
        grupoOrden: 1,
      ),
      PruebaModel(
        id: 'p3',
        etapaId: 'e1',
        grupo: 'Grupo A',
        nombre: 'Opcional 1',
        descripcion: '...',
        tipo: TipoPrueba.opcional,
        orden: 3,
        grupoOrden: 1,
      ),
      PruebaModel(
        id: 'p4',
        etapaId: 'e1',
        grupo: 'Grupo B',
        nombre: 'Básica 3',
        descripcion: '...',
        tipo: TipoPrueba.basico,
        orden: 4,
        grupoOrden: 2,
      ),
    ];

    final progreso =
        construirProgreso(
          etapas: [etapa],
          pruebas: pruebas,
          completadas: {'p1', 'p3', 'p4'},
        ).single;

    expect(progreso.totalBasicos, 3);
    expect(progreso.basicosCompletados, 2);
    expect(progreso.totalOpcionales, 1);
    expect(progreso.opcionalesCompletados, 1);
    expect(progreso.completa, isFalse);
    expect(progreso.porcentaje, closeTo(2 / 3, 0.001));

    final grupoA = progreso.grupos.first;
    expect(grupoA.nombre, 'Grupo A');
    expect(grupoA.basicosCompletados, 1);
    expect(grupoA.totalBasicos, 2);
    expect(grupoA.opcionalesCompletados, 1);
    expect(grupoA.completo, isFalse);

    final grupoB = progreso.grupos.last;
    expect(grupoB.completo, isTrue);
  });

  test('Un grupo electivo se completa con el mínimo solicitado', () {
    final etapa = EtapaModel(
      id: 'e2',
      rama: RamaScout.tropa,
      codigo: 'tropa_scout_bolivar',
      nombre: 'Scout de Bolívar',
      orden: 4,
      esMaximaInsignia: true,
    );

    final pruebas = List.generate(
      3,
      (index) => PruebaModel(
        id: 'opt$index',
        etapaId: 'e2',
        grupo: 'Desarrollo Personal',
        nombre: 'Opción $index',
        descripcion: '...',
        tipo: TipoPrueba.opcional,
        orden: index + 1,
        grupoOrden: 1,
        grupoMinimo: 2,
      ),
    );

    final conUna =
        construirProgreso(
          etapas: [etapa],
          pruebas: pruebas,
          completadas: {'opt0'},
        ).single;

    expect(conUna.grupos.single.esElectivo, isTrue);
    expect(conUna.grupos.single.completadosRequeridos, 1);
    expect(conUna.grupos.single.totalRequeridos, 2);
    expect(conUna.grupos.single.completo, isFalse);
    expect(conUna.completa, isFalse);

    final conDos =
        construirProgreso(
          etapas: [etapa],
          pruebas: pruebas,
          completadas: {'opt0', 'opt2'},
        ).single;

    expect(conDos.grupos.single.completo, isTrue);
    expect(conDos.completa, isTrue);
    expect(conDos.porcentaje, 1);
  });

  test('El total cuenta básicas y solo los opcionales requeridos', () {
    final etapa = EtapaModel(
      id: 'e3',
      rama: RamaScout.tropa,
      codigo: 'tropa_prueba',
      nombre: 'Prueba',
      orden: 1,
      esMaximaInsignia: false,
    );

    final pruebas = [
      PruebaModel(
        id: 'b1',
        etapaId: 'e3',
        grupo: 'Grupo mixto',
        nombre: 'Básica 1',
        descripcion: '...',
        tipo: TipoPrueba.basico,
        orden: 1,
        grupoOrden: 1,
        grupoMinimo: 2,
      ),
      PruebaModel(
        id: 'b2',
        etapaId: 'e3',
        grupo: 'Grupo mixto',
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
          etapaId: 'e3',
          grupo: 'Grupo mixto',
          nombre: 'Opcional $index',
          descripcion: '...',
          tipo: TipoPrueba.opcional,
          orden: index + 3,
          grupoOrden: 1,
          grupoMinimo: 2,
        ),
      ),
    ];

    final progreso =
        construirProgreso(
          etapas: [etapa],
          pruebas: pruebas,
          completadas: {'b1', 'b2', 'o0', 'o1', 'o2'},
        ).single;

    final grupo = progreso.grupos.single;
    expect(grupo.totalBasicos, 2);
    expect(grupo.totalOpcionales, 3);
    expect(grupo.totalRequeridos, 4);
    expect(grupo.completadosRequeridos, 4);
    expect(grupo.completo, isTrue);
  });
}
