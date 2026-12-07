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
    this.basicosRequeridos = 0,
    this.opcionalesRequeridos = 0,
    this.personalesRequeridos = 0,
    this.indicadoresRequeridos = 0,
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
  final int basicosRequeridos;
  final int opcionalesRequeridos;
  final int personalesRequeridos;
  final int indicadoresRequeridos;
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
      basicosRequeridos: parseInt(json['basicos_requeridos']),
      opcionalesRequeridos: parseInt(json['opcionales_requeridos']),
      personalesRequeridos: parseInt(json['personales_requeridos']),
      indicadoresRequeridos: parseInt(json['indicadores_requeridos']),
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
      'basicos_requeridos': basicosRequeridos,
      'opcionales_requeridos': opcionalesRequeridos,
      'personales_requeridos': personalesRequeridos,
      'indicadores_requeridos': indicadoresRequeridos,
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
    int? basicosRequeridos,
    int? opcionalesRequeridos,
    int? personalesRequeridos,
    int? indicadoresRequeridos,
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
      basicosRequeridos: basicosRequeridos ?? this.basicosRequeridos,
      opcionalesRequeridos: opcionalesRequeridos ?? this.opcionalesRequeridos,
      personalesRequeridos: personalesRequeridos ?? this.personalesRequeridos,
      indicadoresRequeridos:
          indicadoresRequeridos ?? this.indicadoresRequeridos,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
