import '../../../../data/models/etapa_model.dart';
import '../../../../data/models/indicador_logro_model.dart';
import '../../../../data/models/logro_joven_model.dart';

class IndicadorEstado {
  const IndicadorEstado({required this.indicador, this.logro});

  final IndicadorLogroModel indicador;
  final LogroJovenModel? logro;

  bool get asignado => logro != null;
  bool get cumplido => logro?.fechaReal != null;
  String? get etapaId => logro?.etapaId;
}

class LogroIndicadoresEtapa {
  const LogroIndicadoresEtapa({
    required this.etapa,
    required this.meta,
    required this.asignados,
    required this.cumplidos,
    required this.indicadores,
  });

  final EtapaModel etapa;
  final int meta;
  final int asignados;
  final int cumplidos;
  final List<IndicadorEstado> indicadores;

  bool get completa => meta > 0 && cumplidos >= meta;
  bool get llena => meta > 0 && asignados >= meta;

  double get porcentaje {
    if (meta == 0) return 0;
    return (cumplidos / meta).clamp(0.0, 1.0).toDouble();
  }
}

class LogrosIndicadoresProgreso {
  const LogrosIndicadoresProgreso({
    required this.etapas,
    required this.catalogo,
    required this.totalIndicadores,
    required this.totalAsignados,
    required this.totalCumplidos,
  });

  final List<LogroIndicadoresEtapa> etapas;
  final List<IndicadorEstado> catalogo;
  final int totalIndicadores;
  final int totalAsignados;
  final int totalCumplidos;

  double get porcentajeGlobal {
    if (totalIndicadores == 0) return 0;
    return (totalCumplidos / totalIndicadores).clamp(0.0, 1.0).toDouble();
  }

  LogroIndicadoresEtapa? get etapaMaxima {
    if (etapas.isEmpty) return null;
    for (final etapa in etapas) {
      if (etapa.etapa.esMaximaInsignia) return etapa;
    }
    return etapas.last;
  }

  int get totalRequeridosCamino =>
      etapas.fold(0, (total, etapa) => total + etapa.meta);

  int get totalCumplidosCamino => etapas.fold(
    0,
    (total, etapa) => total + etapa.cumplidos.clamp(0, etapa.meta),
  );

  int get restantesCamino {
    final restantes = totalRequeridosCamino - totalCumplidosCamino;
    return restantes < 0 ? 0 : restantes;
  }

  double get porcentajeCamino {
    final total = totalRequeridosCamino;
    if (total == 0) return 0;
    return (totalCumplidosCamino / total).clamp(0.0, 1.0).toDouble();
  }

  LogroIndicadoresEtapa? get etapaActual {
    if (etapas.isEmpty) return null;
    for (final etapa in etapas) {
      if (!etapa.completa) return etapa;
    }
    return etapas.last;
  }

  int get etapaActualIndex {
    if (etapas.isEmpty) return -1;
    final actual = etapaActual;
    if (actual == null) return -1;
    return etapas.indexWhere((item) => item.etapa.id == actual.etapa.id);
  }

  List<String> get areas {
    final valores = <String, int>{};
    for (final item in catalogo) {
      valores[item.indicador.area] = item.indicador.areaOrden;
    }
    final lista =
        valores.keys.toList()
          ..sort((a, b) => (valores[a] ?? 0).compareTo(valores[b] ?? 0));
    return lista;
  }
}

LogrosIndicadoresProgreso construirLogrosIndicadoresProgreso({
  required List<EtapaModel> etapas,
  required List<IndicadorLogroModel> indicadores,
  required List<LogroJovenModel> logros,
}) {
  final logroPorIndicador = {
    for (final logro in logros) logro.indicadorId: logro,
  };

  final catalogo = [
    for (final indicador in indicadores)
      IndicadorEstado(
        indicador: indicador,
        logro: logroPorIndicador[indicador.id],
      ),
  ]..sort((a, b) {
    final area = a.indicador.areaOrden.compareTo(b.indicador.areaOrden);
    return area != 0 ? area : a.indicador.orden.compareTo(b.indicador.orden);
  });

  final etapasOrdenadas = [...etapas]
    ..sort((a, b) => a.orden.compareTo(b.orden));

  final etapasProgreso =
      etapasOrdenadas.map((etapa) {
        final asignados =
            catalogo.where((item) => item.etapaId == etapa.id).toList();
        final cumplidos = asignados.where((item) => item.cumplido).length;
        return LogroIndicadoresEtapa(
          etapa: etapa,
          meta: etapa.indicadoresRequeridos,
          asignados: asignados.length,
          cumplidos: cumplidos,
          indicadores: asignados,
        );
      }).toList();

  return LogrosIndicadoresProgreso(
    etapas: etapasProgreso,
    catalogo: catalogo,
    totalIndicadores: catalogo.length,
    totalAsignados: catalogo.where((item) => item.asignado).length,
    totalCumplidos: catalogo.where((item) => item.cumplido).length,
  );
}
