import '../../core/constants/enums.dart';

class EquipoRegistroModel {
  const EquipoRegistroModel({
    required this.id,
    required this.nombre,
    required this.esSinAsignar,
  });

  final String id;
  final String nombre;
  final bool esSinAsignar;

  factory EquipoRegistroModel.fromJson(Map<String, dynamic> json) {
    return EquipoRegistroModel(
      id: json['equipo_id'] as String,
      nombre: json['equipo_nombre'] as String,
      esSinAsignar: json['es_sin_asignar'] as bool? ?? false,
    );
  }
}

class UnidadRegistroModel {
  const UnidadRegistroModel({
    required this.id,
    required this.nombre,
    required this.tipo,
    required this.equipos,
  });

  final String id;
  final String nombre;
  final RamaScout tipo;
  final List<EquipoRegistroModel> equipos;

  EquipoRegistroModel? get equipoPorDefecto {
    for (final equipo in equipos) {
      if (equipo.esSinAsignar) return equipo;
    }
    return equipos.isEmpty ? null : equipos.first;
  }

  static List<UnidadRegistroModel> fromRows(List<dynamic> rows) {
    final unidades = <String, UnidadRegistroModel>{};

    for (final row in rows) {
      final json = row as Map<String, dynamic>;
      final id = json['unidad_id'] as String;
      final existente = unidades[id];
      final equipo = EquipoRegistroModel.fromJson(json);

      if (existente == null) {
        unidades[id] = UnidadRegistroModel(
          id: id,
          nombre: json['unidad_nombre'] as String,
          tipo: RamaScout.fromDb(json['tipo'] as String),
          equipos: [equipo],
        );
      } else {
        existente.equipos.add(equipo);
      }
    }

    return unidades.values.toList();
  }
}
