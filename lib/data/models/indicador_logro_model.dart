import '../../core/constants/enums.dart';
import '../../core/utils/json_utils.dart';

class IndicadorLogroModel {
  const IndicadorLogroModel({
    required this.id,
    required this.etapaId,
    required this.rama,
    required this.area,
    required this.areaOrden,
    required this.orden,
    required this.descripcion,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String etapaId;
  final RamaScout rama;
  final String area;
  final int areaOrden;
  final int orden;
  final String descripcion;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory IndicadorLogroModel.fromJson(Map<String, dynamic> json) {
    return IndicadorLogroModel(
      id: json['id'] as String,
      etapaId: json['etapa_id'] as String,
      rama: RamaScout.fromDb(json['rama'] as String? ?? 'manada'),
      area: json['area'] as String? ?? '',
      areaOrden: parseInt(json['area_orden']),
      orden: parseInt(json['orden']),
      descripcion: json['descripcion'] as String? ?? '',
      createdAt: parseDate(json['created_at']),
      updatedAt: parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'etapa_id': etapaId,
      'rama': rama.dbValue,
      'area': area,
      'area_orden': areaOrden,
      'orden': orden,
      'descripcion': descripcion,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  IndicadorLogroModel copyWith({
    String? area,
    int? areaOrden,
    int? orden,
    String? descripcion,
  }) {
    return IndicadorLogroModel(
      id: id,
      etapaId: etapaId,
      rama: rama,
      area: area ?? this.area,
      areaOrden: areaOrden ?? this.areaOrden,
      orden: orden ?? this.orden,
      descripcion: descripcion ?? this.descripcion,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
