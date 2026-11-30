import '../../core/constants/enums.dart';
import '../../core/utils/json_utils.dart';

class SubgrupoModel {
  const SubgrupoModel({
    required this.id,
    required this.nombre,
    required this.tipo,
    required this.rama,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String nombre;
  final TipoSubgrupo tipo;
  final RamaScout rama;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory SubgrupoModel.fromJson(Map<String, dynamic> json) {
    return SubgrupoModel(
      id: json['id'] as String,
      nombre: json['nombre'] as String? ?? '',
      tipo: TipoSubgrupo.fromDb(json['tipo'] as String? ?? 'patrulla'),
      rama: RamaScout.fromDb(json['rama'] as String? ?? 'tropa'),
      createdAt: parseDate(json['created_at']),
      updatedAt: parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'tipo': tipo.dbValue,
      'rama': rama.dbValue,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  SubgrupoModel copyWith({
    String? nombre,
    TipoSubgrupo? tipo,
    RamaScout? rama,
  }) {
    return SubgrupoModel(
      id: id,
      nombre: nombre ?? this.nombre,
      tipo: tipo ?? this.tipo,
      rama: rama ?? this.rama,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
