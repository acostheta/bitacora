import '../../core/utils/json_utils.dart';

class ClanMetaModel {
  const ClanMetaModel({
    required this.id,
    required this.jovenId,
    required this.etapaId,
    this.actividadId,
    this.personalId,
    this.fechaMeta,
    this.fechaReal,
    this.nota,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String jovenId;
  final String etapaId;
  final String? actividadId;
  final String? personalId;
  final DateTime? fechaMeta;
  final DateTime? fechaReal;
  final String? nota;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get completada => fechaReal != null;

  factory ClanMetaModel.fromJson(Map<String, dynamic> json) {
    return ClanMetaModel(
      id: json['id'] as String,
      jovenId: json['joven_id'] as String,
      etapaId: json['etapa_id'] as String,
      actividadId: json['actividad_id'] as String?,
      personalId: json['personal_id'] as String?,
      fechaMeta: parseDate(json['fecha_meta']),
      fechaReal: parseDate(json['fecha_real']),
      nota: json['nota'] as String?,
      createdAt: parseDate(json['created_at']),
      updatedAt: parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'joven_id': jovenId,
      'etapa_id': etapaId,
      'actividad_id': actividadId,
      'personal_id': personalId,
      'fecha_meta': fechaMeta?.toIso8601String(),
      'fecha_real': fechaReal?.toIso8601String(),
      'nota': nota,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  ClanMetaModel copyWith({
    DateTime? fechaMeta,
    DateTime? fechaReal,
    String? nota,
    bool clearFechaMeta = false,
    bool clearFechaReal = false,
    bool clearNota = false,
  }) {
    return ClanMetaModel(
      id: id,
      jovenId: jovenId,
      etapaId: etapaId,
      actividadId: actividadId,
      personalId: personalId,
      fechaMeta: clearFechaMeta ? null : (fechaMeta ?? this.fechaMeta),
      fechaReal: clearFechaReal ? null : (fechaReal ?? this.fechaReal),
      nota: clearNota ? null : (nota ?? this.nota),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
