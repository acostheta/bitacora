enum RolUsuario {
  admin,
  adulto,
  joven;

  static RolUsuario fromDb(String value) {
    return RolUsuario.values.firstWhere(
      (rol) => rol.name == value,
      orElse: () => throw FormatException('Rol desconocido: $value'),
    );
  }

  String get dbValue => name;

  String get label {
    switch (this) {
      case RolUsuario.admin:
        return 'Administrador';
      case RolUsuario.adulto:
        return 'Adulto';
      case RolUsuario.joven:
        return 'Joven';
    }
  }

  bool get esAdmin => this == RolUsuario.admin;
  bool get esAdulto => this == RolUsuario.adulto;
  bool get esJoven => this == RolUsuario.joven;
}

enum RamaScout {
  manada,
  tropa,
  comunidad,
  clan;

  static RamaScout fromDb(String value) {
    return RamaScout.values.firstWhere(
      (rama) => rama.name == value,
      orElse: () => throw FormatException('Rama desconocida: $value'),
    );
  }

  String get dbValue => name;

  String get label {
    switch (this) {
      case RamaScout.manada:
        return 'Manada';
      case RamaScout.tropa:
        return 'Tropa';
      case RamaScout.comunidad:
        return 'Comunidad';
      case RamaScout.clan:
        return 'Clan';
    }
  }

  bool get tieneCatalogo => this != RamaScout.comunidad;

  bool get admiteSubgrupo =>
      this == RamaScout.tropa || this == RamaScout.comunidad;
}

enum TipoSubgrupo {
  patrulla,
  equipo;

  static TipoSubgrupo fromDb(String value) {
    return TipoSubgrupo.values.firstWhere(
      (tipo) => tipo.name == value,
      orElse:
          () => throw FormatException('Tipo de subgrupo desconocido: $value'),
    );
  }

  String get dbValue => name;

  String get label {
    switch (this) {
      case TipoSubgrupo.patrulla:
        return 'Patrulla';
      case TipoSubgrupo.equipo:
        return 'Equipo';
    }
  }
}

enum TipoPrueba {
  basico,
  opcional;

  static TipoPrueba fromDb(String value) {
    return TipoPrueba.values.firstWhere(
      (tipo) => tipo.name == value,
      orElse: () => throw FormatException('Tipo de prueba desconocido: $value'),
    );
  }

  String get dbValue => name;

  String get label => this == TipoPrueba.basico ? 'Básica' : 'Opcional';
}

enum TipoMedia {
  foto,
  video;

  static TipoMedia fromDb(String value) {
    return TipoMedia.values.firstWhere(
      (tipo) => tipo.name == value,
      orElse: () => throw FormatException('Tipo de media desconocido: $value'),
    );
  }

  String get dbValue => name;

  String get label => this == TipoMedia.foto ? 'Foto' : 'Video';
}
