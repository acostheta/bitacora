import 'dart:math' as math;

import '../../../../data/models/clan_actividad_model.dart';
import '../../../../data/models/clan_actividad_personal_model.dart';
import '../../../../data/models/etapa_model.dart';
import '../../../../data/models/evidencia_model.dart';

class ClanProgresoEtapa {
  const ClanProgresoEtapa({
    required this.etapa,
    required this.basicosCompletados,
    required this.opcionalesCompletados,
    required this.personalesCompletados,
  });

  final EtapaModel etapa;
  final int basicosCompletados;
  final int opcionalesCompletados;
  final int personalesCompletados;

  int get basicosRequeridos => etapa.basicosRequeridos;
  int get opcionalesRequeridos => etapa.opcionalesRequeridos;
  int get personalesRequeridos => etapa.personalesRequeridos;

  int get totalRequeridos =>
      basicosRequeridos + opcionalesRequeridos + personalesRequeridos;

  int get completadosRequeridos =>
      _min(basicosCompletados, basicosRequeridos) +
      _min(opcionalesCompletados, opcionalesRequeridos) +
      _min(personalesCompletados, personalesRequeridos);

  int get faltanBasicos => math.max(basicosRequeridos - basicosCompletados, 0);
  int get faltanOpcionales =>
      math.max(opcionalesRequeridos - opcionalesCompletados, 0);
  int get faltanPersonales =>
      math.max(personalesRequeridos - personalesCompletados, 0);

  bool get iniciada =>
      basicosCompletados > 0 ||
      opcionalesCompletados > 0 ||
      personalesCompletados > 0;

  bool get completa =>
      totalRequeridos > 0 &&
      basicosCompletados >= basicosRequeridos &&
      opcionalesCompletados >= opcionalesRequeridos &&
      personalesCompletados >= personalesRequeridos;

  double get porcentaje {
    if (totalRequeridos == 0) return 0;
    return (completadosRequeridos / totalRequeridos).clamp(0, 1);
  }

  int get basicosValidos => _min(basicosCompletados, basicosRequeridos);
  int get opcionalesValidos =>
      _min(opcionalesCompletados, opcionalesRequeridos);
  int get personalesValidos =>
      _min(personalesCompletados, personalesRequeridos);

  static int _min(int a, int b) => a < b ? a : b;
}

List<ClanProgresoEtapa> construirClanProgreso({
  required List<EtapaModel> etapas,
  required List<ClanActividadModel> actividades,
  required List<ClanActividadPersonalModel> personales,
  required List<EvidenciaModel> evidencias,
}) {
  final actividadesPorId = {
    for (final actividad in actividades) actividad.id: actividad,
  };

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

    final actividadesCompletadas = <String>{
      for (final evidencia in evidenciasEtapa)
        if (evidencia.clanActividadId != null) evidencia.clanActividadId!,
    };

    final personalesCompletadas = <String>{
      for (final evidencia in evidenciasEtapa)
        if (evidencia.clanPersonalId != null) evidencia.clanPersonalId!,
    };

    var basicos = 0;
    var opcionales = 0;
    for (final actividadId in actividadesCompletadas) {
      final actividad = actividadesPorId[actividadId];
      if (actividad == null) continue;
      if (actividad.esBasico) {
        basicos++;
      } else {
        opcionales++;
      }
    }

    final personalesEtapa = personales.where(
      (personal) =>
          personal.etapaId == etapa.id &&
          personalesCompletadas.contains(personal.id),
    );

    return ClanProgresoEtapa(
      etapa: etapa,
      basicosCompletados: basicos,
      opcionalesCompletados: opcionales,
      personalesCompletados: personalesEtapa.length,
    );
  }).toList();
}

ClanProgresoEtapa? etapaClanActual(List<ClanProgresoEtapa> progreso) {
  if (progreso.isEmpty) return null;
  for (final etapa in progreso) {
    if (!etapa.completa) return etapa;
  }
  return progreso.last;
}
