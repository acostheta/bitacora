import '../../../../data/models/etapa_model.dart';
import '../../../../data/models/indicador_logro_model.dart';

class LogroAreaProgreso {
  const LogroAreaProgreso({
    required this.area,
    required this.areaOrden,
    required this.indicadores,
    required this.completados,
  });

  final String area;
  final int areaOrden;
  final List<IndicadorLogroModel> indicadores;
  final Set<String> completados;

  int get total => indicadores.length;
  int get logrados =>
      indicadores
          .where((indicador) => completados.contains(indicador.id))
          .length;
  double get porcentaje {
    if (total == 0) return 0;
    return (logrados / total).clamp(0.0, 1.0).toDouble();
  }

  bool get completa => total > 0 && logrados == total;
}

class LogroEtapaProgreso {
  const LogroEtapaProgreso({
    required this.etapa,
    required this.indicadores,
    required this.areas,
    required this.completados,
  });

  final EtapaModel etapa;
  final List<IndicadorLogroModel> indicadores;
  final List<LogroAreaProgreso> areas;
  final Set<String> completados;

  int get total => indicadores.length;
  int get logrados =>
      indicadores
          .where((indicador) => completados.contains(indicador.id))
          .length;
  double get porcentaje {
    if (total == 0) return 0;
    return (logrados / total).clamp(0.0, 1.0).toDouble();
  }

  bool get completa => total > 0 && logrados == total;
}

List<LogroEtapaProgreso> construirLogrosProgreso({
  required List<EtapaModel> etapas,
  required List<IndicadorLogroModel> indicadores,
  required Set<String> completados,
}) {
  final porEtapa = <String, List<IndicadorLogroModel>>{};
  for (final indicador in indicadores) {
    porEtapa.putIfAbsent(indicador.etapaId, () => []).add(indicador);
  }

  final etapasOrdenadas = [...etapas]
    ..sort((a, b) => a.orden.compareTo(b.orden));

  return etapasOrdenadas.map((etapa) {
    final items =
        (porEtapa[etapa.id] ?? [])..sort((a, b) {
          final area = a.areaOrden.compareTo(b.areaOrden);
          return area != 0 ? area : a.orden.compareTo(b.orden);
        });

    final areasMap = <String, List<IndicadorLogroModel>>{};
    for (final item in items) {
      areasMap.putIfAbsent(item.area, () => []).add(item);
    }

    final areas =
        areasMap.entries.map((entry) {
            final lista =
                entry.value..sort((a, b) => a.orden.compareTo(b.orden));
            return LogroAreaProgreso(
              area: entry.key,
              areaOrden: lista.first.areaOrden,
              indicadores: lista,
              completados: completados,
            );
          }).toList()
          ..sort((a, b) => a.areaOrden.compareTo(b.areaOrden));

    return LogroEtapaProgreso(
      etapa: etapa,
      indicadores: items,
      areas: areas,
      completados: completados,
    );
  }).toList();
}

LogroEtapaProgreso? etapaLogroActual(List<LogroEtapaProgreso> progreso) {
  if (progreso.isEmpty) return null;
  for (final etapa in progreso) {
    if (!etapa.completa) return etapa;
  }
  return progreso.last;
}
