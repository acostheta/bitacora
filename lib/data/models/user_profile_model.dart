import '../../core/constants/enums.dart';
import '../../core/utils/json_utils.dart';

class UserProfileModel {
  const UserProfileModel({
    required this.id,
    required this.nombres,
    required this.apellidos,
    required this.email,
    required this.rol,
    required this.activo,
    this.fechaNacimiento,
    this.avatarUrl,
    this.rama,
    this.subgrupoId,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String nombres;
  final String apellidos;
  final String email;
  final DateTime? fechaNacimiento;
  final String? avatarUrl;
  final RolUsuario rol;
  final RamaScout? rama;
  final String? subgrupoId;
  final bool activo;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get nombreCompleto {
    final partes = [
      nombres,
      apellidos,
    ].map((parte) => parte.trim()).where((parte) => parte.isNotEmpty);
    return partes.join(' ');
  }

  String get iniciales {
    final n = nombres.trim();
    final a = apellidos.trim();
    final inicialNombre = n.isEmpty ? '' : n[0].toUpperCase();
    final inicialApellido = a.isEmpty ? '' : a[0].toUpperCase();
    return '$inicialNombre$inicialApellido';
  }

  bool get esJovenTropa => rol == RolUsuario.joven && rama == RamaScout.tropa;

  bool get estaPendiente =>
      !activo || (rol == RolUsuario.joven && rama == null);

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    final ramaDb = json['rama'] as String?;
    return UserProfileModel(
      id: json['id'] as String,
      nombres: json['nombres'] as String? ?? '',
      apellidos: json['apellidos'] as String? ?? '',
      email: json['email'] as String? ?? '',
      fechaNacimiento: parseDate(json['fecha_nacimiento']),
      avatarUrl: json['avatar_url'] as String?,
      rol: RolUsuario.fromDb(json['rol'] as String? ?? 'joven'),
      rama: ramaDb == null ? null : RamaScout.fromDb(ramaDb),
      subgrupoId: json['subgrupo_id'] as String?,
      activo: parseBool(json['activo']),
      createdAt: parseDate(json['created_at']),
      updatedAt: parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombres': nombres,
      'apellidos': apellidos,
      'email': email,
      'fecha_nacimiento': fechaNacimiento?.toIso8601String(),
      'avatar_url': avatarUrl,
      'rol': rol.dbValue,
      'rama': rama?.dbValue,
      'subgrupo_id': subgrupoId,
      'activo': activo,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  UserProfileModel copyWith({
    String? nombres,
    String? apellidos,
    String? email,
    DateTime? fechaNacimiento,
    String? avatarUrl,
    RolUsuario? rol,
    RamaScout? rama,
    String? subgrupoId,
    bool? activo,
  }) {
    return UserProfileModel(
      id: id,
      nombres: nombres ?? this.nombres,
      apellidos: apellidos ?? this.apellidos,
      email: email ?? this.email,
      fechaNacimiento: fechaNacimiento ?? this.fechaNacimiento,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      rol: rol ?? this.rol,
      rama: rama ?? this.rama,
      subgrupoId: subgrupoId ?? this.subgrupoId,
      activo: activo ?? this.activo,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
