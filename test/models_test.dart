import 'package:bitacora/core/constants/enums.dart';
import 'package:bitacora/data/models/prueba_model.dart';
import 'package:bitacora/data/models/user_profile_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Comunidad tiene catálogo de indicadores', () {
    expect(RamaScout.comunidad.tieneCatalogo, isTrue);
    expect(RamaScout.tropa.tieneCatalogo, isTrue);
    expect(RamaScout.tropa.admiteSubgrupo, isTrue);
    expect(RamaScout.manada.admiteSubgrupo, isFalse);
  });

  test('UserProfileModel interpreta un perfil de Tropa', () {
    final perfil = UserProfileModel.fromJson({
      'id': '11111111-1111-1111-1111-111111111111',
      'nombres': 'Joven',
      'apellidos': 'Tropa',
      'email': 'joven@bitacora.dev',
      'rol': 'joven',
      'rama': 'tropa',
      'subgrupo_id': '22222222-2222-2222-2222-222222222222',
      'activo': true,
    });

    expect(perfil.nombreCompleto, 'Joven Tropa');
    expect(perfil.rol, RolUsuario.joven);
    expect(perfil.rama, RamaScout.tropa);
    expect(perfil.esJovenTropa, isTrue);
    expect(perfil.estaPendiente, isFalse);
  });

  test('PruebaModel distingue básicos y opcionales', () {
    final basica = PruebaModel.fromJson({
      'id': 'p1',
      'etapa_id': 'e1',
      'grupo': 'Nudos y Amarres',
      'nombre': 'Nudos básicos',
      'descripcion': 'Realizar los nudos.',
      'tipo': 'basico',
      'orden': 1,
      'grupo_orden': 1,
      'grupo_minimo': 2,
    });

    final opcional = basica.copyWith(tipo: TipoPrueba.opcional);

    expect(basica.esBasico, isTrue);
    expect(opcional.esOpcional, isTrue);
    expect(basica.tipo.label, 'Básica');
    expect(basica.grupoMinimo, 2);
  });
}
