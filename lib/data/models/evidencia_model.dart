import '../../core/constants/enums.dart';
import '../../core/utils/json_utils.dart';

class EvidenciaModel {
  const EvidenciaModel({
    required this.id,
    required this.jovenId,
    required this.mediaPath,
    required this.mediaTipo,
    required this.descripcion,
    this.pruebaId,
    this.clanEtapaId,
    this.clanActividadId,
    this.clanPersonalId,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String jovenId;
  final String? pruebaId;
  final String? clanEtapaId;
  final String? clanActividadId;
  final String? clanPersonalId;
  final String mediaPath;
  final TipoMedia mediaTipo;
  final String descripcion;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get esFoto => mediaTipo == TipoMedia.foto;
  bool get esVideo => mediaTipo == TipoMedia.video;
  bool get esClan => clanEtapaId != null;

  factory EvidenciaModel.fromJson(Map<String, dynamic> json) {
    return EvidenciaModel(
      id: json['id'] as String,
      jovenId: json['joven_id'] as String,
      pruebaId: json['prueba_id'] as String?,
      clanEtapaId: json['clan_etapa_id'] as String?,
      clanActividadId: json['clan_actividad_id'] as String?,
      clanPersonalId: json['clan_personal_id'] as String?,
      mediaPath: json['media_path'] as String? ?? '',
      mediaTipo: TipoMedia.fromDb(json['media_tipo'] as String? ?? 'foto'),
      descripcion: json['descripcion'] as String? ?? '',
      createdAt: parseDate(json['created_at']),
      updatedAt: parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'joven_id': jovenId,
      'prueba_id': pruebaId,
      'clan_etapa_id': clanEtapaId,
      'clan_actividad_id': clanActividadId,
      'clan_personal_id': clanPersonalId,
      'media_path': mediaPath,
      'media_tipo': mediaTipo.dbValue,
      'descripcion': descripcion,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  EvidenciaModel copyWith({
    String? mediaPath,
    TipoMedia? mediaTipo,
    String? descripcion,
  }) {
    return EvidenciaModel(
      id: id,
      jovenId: jovenId,
      pruebaId: pruebaId,
      clanEtapaId: clanEtapaId,
      clanActividadId: clanActividadId,
      clanPersonalId: clanPersonalId,
      mediaPath: mediaPath ?? this.mediaPath,
      mediaTipo: mediaTipo ?? this.mediaTipo,
      descripcion: descripcion ?? this.descripcion,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
