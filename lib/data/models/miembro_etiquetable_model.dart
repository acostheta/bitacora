import '../../core/utils/json_utils.dart';

class MiembroEtiquetableModel {
  const MiembroEtiquetableModel({
    required this.id,
    required this.nombres,
    required this.apellidos,
    this.subgrupoId,
    this.subgrupoNombre,
    this.unidadId,
    this.unidadNombre,
    this.esMiEquipo = false,
  });

  final String id;
  final String nombres;
  final String apellidos;
  final String? subgrupoId;
  final String? subgrupoNombre;
  final String? unidadId;
  final String? unidadNombre;
  final bool esMiEquipo;

  String get nombreCompleto {
    final partes = [
      nombres,
      apellidos,
    ].map((parte) => parte.trim()).where((parte) => parte.isNotEmpty);
    return partes.join(' ');
  }

  factory MiembroEtiquetableModel.fromJson(Map<String, dynamic> json) {
    return MiembroEtiquetableModel(
      id: json['id'] as String,
      nombres: json['nombres'] as String? ?? '',
      apellidos: json['apellidos'] as String? ?? '',
      subgrupoId: json['subgrupo_id'] as String?,
      subgrupoNombre: json['subgrupo_nombre'] as String?,
      unidadId: json['unidad_id'] as String?,
      unidadNombre: json['unidad_nombre'] as String?,
      esMiEquipo: parseBool(json['es_mi_equipo']),
    );
  }
}
