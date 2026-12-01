import '../../core/utils/json_utils.dart';

class ClanActividadPersonalModel {
  const ClanActividadPersonalModel({
    required this.id,
    required this.jovenId,
    required this.etapaId,
    required this.nombre,
    required this.descripcion,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String jovenId;
  final String etapaId;
  final String nombre;
  final String descripcion;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory ClanActividadPersonalModel.fromJson(Map<String, dynamic> json) {
    return ClanActividadPersonalModel(
      id: json['id'] as String,
      jovenId: json['joven_id'] as String,
      etapaId: json['etapa_id'] as String,
      nombre: json['nombre'] as String? ?? '',
      descripcion: json['descripcion'] as String? ?? '',
      createdAt: parseDate(json['created_at']),
      updatedAt: parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'joven_id': jovenId,
      'etapa_id': etapaId,
      'nombre': nombre,
      'descripcion': descripcion,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  ClanActividadPersonalModel copyWith({String? nombre, String? descripcion}) {
    return ClanActividadPersonalModel(
      id: id,
      jovenId: jovenId,
      etapaId: etapaId,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
