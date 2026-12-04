import '../../../../data/models/clan_actividad_model.dart';
import '../../../../data/models/clan_actividad_personal_model.dart';
import '../../../../data/models/etapa_model.dart';
import '../../../../data/models/evidencia_model.dart';
import '../../../../data/models/prueba_model.dart';
import '../../adelanto/domain/progreso.dart';

enum LogroCupoTipo { prueba, clanActividad, clanPersonal }

class LogroCupo {
  const LogroCupo({
    required this.titulo,
    this.referenciaId,
    this.tipo,
    this.fechaReal,
    this.evidencias = 0,
    this.adicional = false,
  });

  const LogroCupo.vacio()
    : titulo = null,
      referenciaId = null,
      tipo = null,
      fechaReal = null,
      evidencias = 0,
      adicional = false;

  final String? titulo;
  final String? referenciaId;
  final LogroCupoTipo? tipo;
  final DateTime? fechaReal;
  final int evidencias;
  final bool adicional;

  bool get completado => referenciaId != null;
}

class LogroCupoGrupo {
  const LogroCupoGrupo({
    required this.nombre,
    required this.orden,
    required this.requeridos,
    required this.cupos,
  });

  final String nombre;
  final int orden;
  final int requeridos;
  final List<LogroCupo> cupos;

  int get completados =>
      cupos.where((cupo) => cupo.completado && !cupo.adicional).length;

  double get porcentaje {
    if (requeridos == 0) return 0;
    return (completados / requeridos).clamp(0.0, 1.0).toDouble();
  }

  bool get completa => requeridos > 0 && completados >= requeridos;
}

class LogroCupoEtapa {
  const LogroCupoEtapa({required this.etapa, required this.grupos});

  final EtapaModel etapa;
  final List<LogroCupoGrupo> grupos;

  int get totalRequeridos =>
      grupos.fold(0, (total, grupo) => total + grupo.requeridos);

  int get completados =>
      grupos.fold(0, (total, grupo) => total + grupo.completados);

  double get porcentaje {
    if (totalRequeridos == 0) return 0;
    return (completados / totalRequeridos).clamp(0.0, 1.0).toDouble();
  }

  bool get completa => totalRequeridos > 0 && completados >= totalRequeridos;
}

List<LogroCupoEtapa> construirCuposPruebas({
  required List<EtapaModel> etapas,
  required List<PruebaModel> pruebas,
  required List<EvidenciaModel> evidencias,
}) {
  final evidenciasPorPrueba = <String, List<EvidenciaModel>>{};
  for (final evidencia in evidencias) {
    final pruebaId = evidencia.pruebaId;
    if (pruebaId == null) continue;
    evidenciasPorPrueba.putIfAbsent(pruebaId, () => []).add(evidencia);
  }

  final progreso = construirProgreso(
    etapas: etapas,
    pruebas: pruebas,
    completadas: evidenciasPorPrueba.keys.toSet(),
  );

  return progreso.map((etapaProgreso) {
    final grupos =
        etapaProgreso.grupos
            .map((grupoProgreso) {
              final minimo =
                  grupoProgreso.esElectivo ? grupoProgreso.minimo : 0;
              final basicas =
                  grupoProgreso.pruebas
                      .where((prueba) => prueba.esBasico)
                      .toList();
              final opcionales =
                  grupoProgreso.pruebas
                      .where((prueba) => prueba.esOpcional)
                      .toList();

              final cupos = <LogroCupo>[];
              for (final prueba in basicas) {
                if (evidenciasPorPrueba.containsKey(prueba.id)) {
                  cupos.add(
                    _cupoPrueba(prueba, evidenciasPorPrueba[prueba.id]!),
                  );
                } else {
                  cupos.add(const LogroCupo.vacio());
                }
              }

              final opcionalesCompletadas =
                  opcionales
                      .where(
                        (prueba) => evidenciasPorPrueba.containsKey(prueba.id),
                      )
                      .toList();
              final opcionalesRequeridas =
                  opcionalesCompletadas.take(minimo).toList();
              for (final prueba in opcionalesRequeridas) {
                cupos.add(_cupoPrueba(prueba, evidenciasPorPrueba[prueba.id]!));
              }
              for (var i = opcionalesRequeridas.length; i < minimo; i++) {
                cupos.add(const LogroCupo.vacio());
              }

              for (final prueba in opcionalesCompletadas.skip(minimo)) {
                cupos.add(
                  _cupoPrueba(
                    prueba,
                    evidenciasPorPrueba[prueba.id]!,
                    adicional: true,
                  ),
                );
              }

              return LogroCupoGrupo(
                nombre: grupoProgreso.nombre,
                orden: grupoProgreso.grupoOrden,
                requeridos: grupoProgreso.totalRequeridos,
                cupos: cupos,
              );
            })
            .where((grupo) => grupo.requeridos > 0 || grupo.cupos.isNotEmpty)
            .toList()
          ..sort((a, b) => a.orden.compareTo(b.orden));

    return LogroCupoEtapa(etapa: etapaProgreso.etapa, grupos: grupos);
  }).toList();
}

List<LogroCupoEtapa> construirCuposClan({
  required List<EtapaModel> etapas,
  required List<ClanActividadModel> actividades,
  required List<ClanActividadPersonalModel> personales,
  required List<EvidenciaModel> evidencias,
}) {
  final evidenciasPorEtapa = <String, List<EvidenciaModel>>{};
  for (final evidencia in evidencias) {
    final etapaId = evidencia.clanEtapaId;
    if (etapaId == null) continue;
    evidenciasPorEtapa.putIfAbsent(etapaId, () => []).add(evidencia);
  }

  final etapasOrdenadas = [...etapas]
    ..sort((a, b) => a.orden.compareTo(b.orden));

  return etapasOrdenadas.map((etapa) {
    final evidenciasEtapa = evidenciasPorEtapa[etapa.id] ?? const [];

    final actividadesEvidencia = <String, List<EvidenciaModel>>{};
    final personalesEvidencia = <String, List<EvidenciaModel>>{};
    for (final evidencia in evidenciasEtapa) {
      final actividadId = evidencia.clanActividadId;
      if (actividadId != null) {
        actividadesEvidencia.putIfAbsent(actividadId, () => []).add(evidencia);
      }
      final personalId = evidencia.clanPersonalId;
      if (personalId != null) {
        personalesEvidencia.putIfAbsent(personalId, () => []).add(evidencia);
      }
    }

    final basicas =
        actividades.where((actividad) => actividad.esBasico).toList()
          ..sort(_compararActividades);
    final opcionales =
        actividades.where((actividad) => actividad.esOpcional).toList()
          ..sort(_compararActividades);

    final basicasCompletadas =
        basicas
            .where(
              (actividad) => actividadesEvidencia.containsKey(actividad.id),
            )
            .toList();
    final opcionalesCompletadas =
        opcionales
            .where(
              (actividad) => actividadesEvidencia.containsKey(actividad.id),
            )
            .toList();
    final personalesCompletadas =
        personales
            .where((personal) => personalesEvidencia.containsKey(personal.id))
            .toList()
          ..sort((a, b) => a.nombre.compareTo(b.nombre));

    final grupos =
        <LogroCupoGrupo>[
              _grupoClan(
                nombre: 'Básicas',
                orden: 0,
                requeridos: etapa.basicosRequeridos,
                completadas: [
                  for (final actividad in basicasCompletadas)
                    _cupoActividad(
                      actividad,
                      actividadesEvidencia[actividad.id]!,
                    ),
                ],
              ),
              _grupoClan(
                nombre: 'Opcionales',
                orden: 1,
                requeridos: etapa.opcionalesRequeridos,
                completadas: [
                  for (final actividad in opcionalesCompletadas)
                    _cupoActividad(
                      actividad,
                      actividadesEvidencia[actividad.id]!,
                    ),
                ],
              ),
              _grupoClan(
                nombre: 'Personales',
                orden: 2,
                requeridos: etapa.personalesRequeridos,
                completadas: [
                  for (final personal in personalesCompletadas)
                    _cupoPersonal(personal, personalesEvidencia[personal.id]!),
                ],
              ),
            ]
            .where((grupo) => grupo.requeridos > 0 || grupo.cupos.isNotEmpty)
            .toList();

    return LogroCupoEtapa(etapa: etapa, grupos: grupos);
  }).toList();
}

LogroCupoGrupo _grupoClan({
  required String nombre,
  required int orden,
  required int requeridos,
  required List<LogroCupo> completadas,
}) {
  final cupos = <LogroCupo>[];
  final requeridas = completadas.take(requeridos).toList();
  cupos.addAll(requeridas);
  for (var i = requeridas.length; i < requeridos; i++) {
    cupos.add(const LogroCupo.vacio());
  }
  for (final cupo in completadas.skip(requeridos)) {
    cupos.add(
      LogroCupo(
        titulo: cupo.titulo,
        referenciaId: cupo.referenciaId,
        tipo: cupo.tipo,
        fechaReal: cupo.fechaReal,
        evidencias: cupo.evidencias,
        adicional: true,
      ),
    );
  }
  return LogroCupoGrupo(
    nombre: nombre,
    orden: orden,
    requeridos: requeridos,
    cupos: cupos,
  );
}

LogroCupo _cupoPrueba(
  PruebaModel prueba,
  List<EvidenciaModel> evidencias, {
  bool adicional = false,
}) {
  return LogroCupo(
    titulo: prueba.nombre,
    referenciaId: prueba.id,
    tipo: LogroCupoTipo.prueba,
    fechaReal: _fechaMasTemprana(evidencias),
    evidencias: evidencias.length,
    adicional: adicional,
  );
}

LogroCupo _cupoActividad(
  ClanActividadModel actividad,
  List<EvidenciaModel> evidencias, {
  bool adicional = false,
}) {
  return LogroCupo(
    titulo: actividad.nombre,
    referenciaId: actividad.id,
    tipo: LogroCupoTipo.clanActividad,
    fechaReal: _fechaMasTemprana(evidencias),
    evidencias: evidencias.length,
    adicional: adicional,
  );
}

LogroCupo _cupoPersonal(
  ClanActividadPersonalModel personal,
  List<EvidenciaModel> evidencias, {
  bool adicional = false,
}) {
  return LogroCupo(
    titulo: personal.nombre,
    referenciaId: personal.id,
    tipo: LogroCupoTipo.clanPersonal,
    fechaReal: _fechaMasTemprana(evidencias),
    evidencias: evidencias.length,
    adicional: adicional,
  );
}

DateTime? _fechaMasTemprana(List<EvidenciaModel> evidencias) {
  DateTime? fecha;
  for (final evidencia in evidencias) {
    final creada = evidencia.createdAt;
    if (creada == null) continue;
    if (fecha == null || creada.isBefore(fecha)) fecha = creada;
  }
  return fecha;
}

int _compararActividades(ClanActividadModel a, ClanActividadModel b) {
  final area = a.areaOrden.compareTo(b.areaOrden);
  if (area != 0) return area;
  final subarea = a.subareaOrden.compareTo(b.subareaOrden);
  if (subarea != 0) return subarea;
  return a.orden.compareTo(b.orden);
}
