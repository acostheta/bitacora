import '../../core/constants/enums.dart';
import '../../core/utils/json_utils.dart';

class ClanActividadModel {
  const ClanActividadModel({
    required this.id,
    required this.area,
    required this.areaOrden,
    required this.subarea,
    required this.subareaOrden,
    required this.nombre,
    required this.descripcion,
    required this.tipo,
    required this.orden,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String area;
  final int areaOrden;
  final String subarea;
  final int subareaOrden;
  final String nombre;
  final String descripcion;
  final TipoPrueba tipo;
  final int orden;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get esBasico => tipo == TipoPrueba.basico;
  bool get esOpcional => tipo == TipoPrueba.opcional;

  factory ClanActividadModel.fromJson(Map<String, dynamic> json) {
    return ClanActividadModel(
      id: json['id'] as String,
      area: json['area'] as String? ?? '',
      areaOrden: parseInt(json['area_orden']),
      subarea: json['subarea'] as String? ?? '',
      subareaOrden: parseInt(json['subarea_orden']),
      nombre: json['nombre'] as String? ?? '',
      descripcion: json['descripcion'] as String? ?? '',
      tipo: TipoPrueba.fromDb(json['tipo'] as String? ?? 'basico'),
      orden: parseInt(json['orden']),
      createdAt: parseDate(json['created_at']),
      updatedAt: parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'area': area,
      'area_orden': areaOrden,
      'subarea': subarea,
      'subarea_orden': subareaOrden,
      'nombre': nombre,
      'descripcion': descripcion,
      'tipo': tipo.dbValue,
      'orden': orden,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  ClanActividadModel copyWith({
    String? area,
    int? areaOrden,
    String? subarea,
    int? subareaOrden,
    String? nombre,
    String? descripcion,
    TipoPrueba? tipo,
    int? orden,
  }) {
    return ClanActividadModel(
      id: id,
      area: area ?? this.area,
      areaOrden: areaOrden ?? this.areaOrden,
      subarea: subarea ?? this.subarea,
      subareaOrden: subareaOrden ?? this.subareaOrden,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      tipo: tipo ?? this.tipo,
      orden: orden ?? this.orden,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
