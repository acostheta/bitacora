import '../../core/constants/enums.dart';
import '../../core/utils/json_utils.dart';

class PruebaModel {
  const PruebaModel({
    required this.id,
    required this.etapaId,
    required this.grupo,
    required this.nombre,
    required this.descripcion,
    required this.tipo,
    required this.orden,
    required this.grupoOrden,
    this.grupoMinimo = 0,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String etapaId;
  final String grupo;
  final String nombre;
  final String descripcion;
  final TipoPrueba tipo;
  final int orden;
  final int grupoOrden;
  final int grupoMinimo;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get esBasico => tipo == TipoPrueba.basico;
  bool get esOpcional => tipo == TipoPrueba.opcional;

  factory PruebaModel.fromJson(Map<String, dynamic> json) {
    return PruebaModel(
      id: json['id'] as String,
      etapaId: json['etapa_id'] as String,
      grupo: json['grupo'] as String? ?? '',
      nombre: json['nombre'] as String? ?? '',
      descripcion: json['descripcion'] as String? ?? '',
      tipo: TipoPrueba.fromDb(json['tipo'] as String? ?? 'basico'),
      orden: parseInt(json['orden']),
      grupoOrden: parseInt(json['grupo_orden']),
      grupoMinimo: parseInt(json['grupo_minimo']),
      createdAt: parseDate(json['created_at']),
      updatedAt: parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'etapa_id': etapaId,
      'grupo': grupo,
      'nombre': nombre,
      'descripcion': descripcion,
      'tipo': tipo.dbValue,
      'orden': orden,
      'grupo_orden': grupoOrden,
      'grupo_minimo': grupoMinimo,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  PruebaModel copyWith({
    String? grupo,
    String? nombre,
    String? descripcion,
    TipoPrueba? tipo,
    int? orden,
    int? grupoOrden,
    int? grupoMinimo,
  }) {
    return PruebaModel(
      id: id,
      etapaId: etapaId,
      grupo: grupo ?? this.grupo,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      tipo: tipo ?? this.tipo,
      orden: orden ?? this.orden,
      grupoOrden: grupoOrden ?? this.grupoOrden,
      grupoMinimo: grupoMinimo ?? this.grupoMinimo,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
