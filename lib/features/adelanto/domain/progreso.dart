import '../../../../data/models/etapa_model.dart';
import '../../../../data/models/prueba_model.dart';

class ProgresoGrupo {
  ProgresoGrupo({
    required this.nombre,
    required this.grupoOrden,
    required this.pruebas,
    required this.completadas,
  });

  final String nombre;
  final int grupoOrden;
  final List<PruebaModel> pruebas;
  final Set<String> completadas;

  int get minimo => pruebas.isEmpty ? 0 : pruebas.first.grupoMinimo;

  bool get esElectivo => minimo > 0;

  int get totalBasicos => pruebas.where((prueba) => prueba.esBasico).length;

  int get basicosCompletados =>
      pruebas
          .where((prueba) => prueba.esBasico && completadas.contains(prueba.id))
          .length;

  int get totalOpcionales =>
      pruebas.where((prueba) => prueba.esOpcional).length;

  int get opcionalesCompletados =>
      pruebas
          .where(
            (prueba) => prueba.esOpcional && completadas.contains(prueba.id),
          )
          .length;

  int get totalRequeridos => totalBasicos + (esElectivo ? minimo : 0);

  int get completadosRequeridos {
    if (!esElectivo) return basicosCompletados;
    final opcionalesValidos =
        opcionalesCompletados > minimo ? minimo : opcionalesCompletados;
    return basicosCompletados + opcionalesValidos;
  }

  bool get completo {
    if (totalBasicos == 0 && minimo == 0) return false;
    return basicosCompletados == totalBasicos &&
        opcionalesCompletados >= minimo;
  }
}

class ProgresoEtapa {
  ProgresoEtapa({required this.etapa, required this.grupos});

  final EtapaModel etapa;
  final List<ProgresoGrupo> grupos;

  int get totalBasicos =>
      grupos.fold(0, (total, grupo) => total + grupo.totalBasicos);

  int get basicosCompletados =>
      grupos.fold(0, (total, grupo) => total + grupo.basicosCompletados);

  int get totalOpcionales =>
      grupos.fold(0, (total, grupo) => total + grupo.totalOpcionales);

  int get opcionalesCompletados =>
      grupos.fold(0, (total, grupo) => total + grupo.opcionalesCompletados);

  int get totalRequeridos =>
      grupos.fold(0, (total, grupo) => total + grupo.totalRequeridos);

  int get requeridosCompletados =>
      grupos.fold(0, (total, grupo) => total + grupo.completadosRequeridos);

  int get gruposCompletos => grupos.where((grupo) => grupo.completo).length;

  bool get completa =>
      grupos.isNotEmpty && grupos.every((grupo) => grupo.completo);

  double get porcentaje {
    if (totalRequeridos == 0) return 0;
    return requeridosCompletados / totalRequeridos;
  }
}

List<ProgresoEtapa> construirProgreso({
  required List<EtapaModel> etapas,
  required List<PruebaModel> pruebas,
  required Set<String> completadas,
}) {
  final etapasOrdenadas = [...etapas]
    ..sort((a, b) => a.orden.compareTo(b.orden));

  return etapasOrdenadas.map((etapa) {
    final pruebasEtapa =
        pruebas.where((prueba) => prueba.etapaId == etapa.id).toList()
          ..sort((a, b) => a.orden.compareTo(b.orden));

    final gruposMap = <String, List<PruebaModel>>{};
    for (final prueba in pruebasEtapa) {
      gruposMap.putIfAbsent(prueba.grupo, () => []).add(prueba);
    }

    final grupos =
        gruposMap.entries.map((entry) {
            final grupoPruebas =
                entry.value..sort((a, b) => a.orden.compareTo(b.orden));
            return ProgresoGrupo(
              nombre: entry.key,
              grupoOrden: grupoPruebas.first.grupoOrden,
              pruebas: grupoPruebas,
              completadas: completadas,
            );
          }).toList()
          ..sort((a, b) => a.grupoOrden.compareTo(b.grupoOrden));

    return ProgresoEtapa(etapa: etapa, grupos: grupos);
  }).toList();
}
