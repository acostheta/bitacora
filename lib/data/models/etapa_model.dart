import '../../core/constants/enums.dart';
import '../../core/utils/json_utils.dart';

class EtapaModel {
  const EtapaModel({
    required this.id,
    required this.rama,
    required this.codigo,
    required this.nombre,
    required this.orden,
    required this.esMaximaInsignia,
    this.descripcion,
    this.insigniaAsset,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final RamaScout rama;
  final String codigo;
  final String nombre;
  final String? descripcion;
  final int orden;
  final bool esMaximaInsignia;
  final String? insigniaAsset;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory EtapaModel.fromJson(Map<String, dynamic> json) {
    return EtapaModel(
      id: json['id'] as String,
      rama: RamaScout.fromDb(json['rama'] as String? ?? 'tropa'),
      codigo: json['codigo'] as String? ?? '',
      nombre: json['nombre'] as String? ?? '',
      descripcion: json['descripcion'] as String?,
      orden: parseInt(json['orden']),
      esMaximaInsignia: parseBool(json['es_maxima_insignia']),
      insigniaAsset: json['insignia_asset'] as String?,
      createdAt: parseDate(json['created_at']),
      updatedAt: parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'rama': rama.dbValue,
      'codigo': codigo,
      'nombre': nombre,
      'descripcion': descripcion,
      'orden': orden,
      'es_maxima_insignia': esMaximaInsignia,
      'insignia_asset': insigniaAsset,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  EtapaModel copyWith({
    String? nombre,
    String? descripcion,
    int? orden,
    bool? esMaximaInsignia,
    String? insigniaAsset,
  }) {
    return EtapaModel(
      id: id,
      rama: rama,
      codigo: codigo,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      orden: orden ?? this.orden,
      esMaximaInsignia: esMaximaInsignia ?? this.esMaximaInsignia,
      insigniaAsset: insigniaAsset ?? this.insigniaAsset,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
