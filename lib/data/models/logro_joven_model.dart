import '../../core/utils/json_utils.dart';

class LogroJovenModel {
  const LogroJovenModel({
    required this.id,
    required this.jovenId,
    required this.indicadorId,
    required this.etapaId,
    this.fechaMeta,
    this.fechaReal,
    this.nota,
    this.createdAt,
  });

  final String id;
  final String jovenId;
  final String indicadorId;
  final String etapaId;
  final DateTime? fechaMeta;
  final DateTime? fechaReal;
  final String? nota;
  final DateTime? createdAt;

  bool get completado => fechaReal != null;

  factory LogroJovenModel.fromJson(Map<String, dynamic> json) {
    return LogroJovenModel(
      id: json['id'] as String,
      jovenId: json['joven_id'] as String,
      indicadorId: json['indicador_id'] as String,
      etapaId: json['etapa_id'] as String,
      fechaMeta: parseDate(json['fecha_meta']),
      fechaReal: parseDate(json['fecha_real']),
      nota: json['nota'] as String?,
      createdAt: parseDate(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'joven_id': jovenId,
      'indicador_id': indicadorId,
      'etapa_id': etapaId,
      'fecha_meta': fechaMeta?.toIso8601String(),
      'fecha_real': fechaReal?.toIso8601String(),
      'nota': nota,
      'created_at': createdAt?.toIso8601String(),
    };
  }

  LogroJovenModel copyWith({
    String? etapaId,
    DateTime? fechaMeta,
    DateTime? fechaReal,
    String? nota,
    bool clearFechaMeta = false,
    bool clearFechaReal = false,
    bool clearNota = false,
  }) {
    return LogroJovenModel(
      id: id,
      jovenId: jovenId,
      indicadorId: indicadorId,
      etapaId: etapaId ?? this.etapaId,
      fechaMeta: clearFechaMeta ? null : (fechaMeta ?? this.fechaMeta),
      fechaReal: clearFechaReal ? null : (fechaReal ?? this.fechaReal),
      nota: clearNota ? null : (nota ?? this.nota),
      createdAt: createdAt,
    );
  }
}
