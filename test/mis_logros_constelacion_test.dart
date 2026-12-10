import 'package:bitacora/core/constants/enums.dart';
import 'package:bitacora/data/models/etapa_model.dart';
import 'package:bitacora/data/models/indicador_logro_model.dart';
import 'package:bitacora/data/models/logro_joven_model.dart';
import 'package:bitacora/data/models/user_profile_model.dart';
import 'package:bitacora/features/adelanto/presentation/providers/rama_seleccionada_provider.dart';
import 'package:bitacora/features/auth/presentation/providers/auth_providers.dart';
import 'package:bitacora/features/logros/domain/logros_progreso.dart';
import 'package:bitacora/features/logros/presentation/providers/logros_providers.dart';
import 'package:bitacora/features/logros/presentation/screens/mis_logros_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _areas = [
  'Corporalidad',
  'Creatividad',
  'Carácter',
  'Afectividad',
  'Sociabilidad',
  'Espiritualidad',
];

class _RamaComunidad extends RamaSeleccionadaNotifier {
  @override
  RamaScout build() => RamaScout.comunidad;
}

LogrosIndicadoresProgreso _progreso() {
  final etapas = [
    for (var i = 0; i < 4; i++)
      EtapaModel(
        id: 'e$i',
        rama: RamaScout.comunidad,
        codigo: 'comunidad_$i',
        nombre: 'Etapa $i',
        orden: i + 1,
        esMaximaInsignia: i == 3,
        insigniaAsset: 'assets/insignias/comunidad/peregrino.png',
        indicadoresRequeridos: 2,
      ),
  ];

  final indicadores = [
    for (var i = 0; i < _areas.length; i++)
      for (var j = 0; j < 2; j++)
        IndicadorLogroModel(
          id: 'i${i}_$j',
          rama: RamaScout.comunidad,
          area: _areas[i],
          areaOrden: i,
          orden: j,
          descripcion: 'Indicador ${_areas[i]} $j',
        ),
  ];

  final logros = [
    LogroJovenModel(
      id: 'l1',
      jovenId: 'p1',
      indicadorId: 'i0_0',
      etapaId: 'e0',
      fechaReal: DateTime(2026, 1, 10),
    ),
    LogroJovenModel(
      id: 'l2',
      jovenId: 'p1',
      indicadorId: 'i0_1',
      etapaId: 'e0',
      fechaMeta: DateTime(2026, 3, 10),
    ),
  ];

  return construirLogrosIndicadoresProgreso(
    etapas: etapas,
    indicadores: indicadores,
    logros: logros,
  );
}

Widget _app(LogrosIndicadoresProgreso progreso) {
  final profile = UserProfileModel(
    id: 'p1',
    nombres: 'Ana',
    apellidos: 'Pérez',
    email: 'ana@example.com',
    rol: RolUsuario.joven,
    activo: true,
    rama: RamaScout.comunidad,
  );

  return ProviderScope(
    overrides: [
      ramaSeleccionadaProvider.overrideWith(_RamaComunidad.new),
      currentProfileProvider.overrideWith((ref) async => profile),
      logrosProgresoProvider.overrideWith((ref) async => progreso),
    ],
    child: const MaterialApp(home: MisLogrosScreen()),
  );
}

void main() {
  testWidgets('La constelación de Comunidad se dibuja en móvil', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(_progreso()));
    await tester.pumpAndSettle();

    expect(find.text('Mis logros'), findsOneWidget);
    expect(find.text('Corporalidad'), findsOneWidget);
    expect(find.text('1/2'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tocar un área abre su mosaico', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(_progreso()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.fitness_center));
    await tester.pumpAndSettle();

    expect(find.text('Tu avance en Corporalidad'), findsOneWidget);
    expect(find.text('Indicadores de esta etapa'), findsOneWidget);
    expect(find.text('Reto de Etapa 0'), findsOneWidget);
    expect(find.text('1 cumplido · 1 reservado en Etapa 0'), findsOneWidget);
    expect(find.text('Marcar logrado'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('El aviso de reservados abre el catálogo filtrado', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(_progreso()));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Te falta cumplir 1 indicador reservado para completar Etapa 0.',
      ),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Ver reservados'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver reservados'));
    await tester.pumpAndSettle();

    expect(find.text('Registrar indicadores'), findsOneWidget);
    expect(find.text('Reservados'), findsWidgets);
    expect(find.text('Marcar logrado'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('La etapa muestra la lista de indicadores reservados', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(_progreso()));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Reservados en Etapa 0'),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Reservados en Etapa 0'), findsOneWidget);
    expect(find.text('1 indicador reservado para esta etapa.'), findsOneWidget);
    expect(find.text('Indicador Corporalidad 1'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('La cabecera muestra el avance hacia la máxima insignia', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(_progreso()));
    await tester.pumpAndSettle();

    expect(find.text('Progreso hacia Etapa 3'), findsOneWidget);
    expect(find.text('Etapa actual: Etapa 0'), findsOneWidget);
    expect(find.textContaining('Camino a'), findsNothing);
    expect(find.text('13%'), findsOneWidget);
    expect(find.text('1/2'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('La constelación se dibuja en pantalla amplia', (tester) async {
    tester.view.physicalSize = const Size(900, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(_progreso()));
    await tester.pumpAndSettle();

    expect(find.text('Espiritualidad'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
