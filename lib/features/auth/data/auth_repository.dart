import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';

class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  static const _timeout = Duration(seconds: 20);

  Session? get currentSession => _client.auth.currentSession;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<void> signIn({required String email, required String password}) {
    return _run(() async {
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    });
  }

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String nombres,
    required String apellidos,
    required String fechaNacimiento,
    required String rol,
    required String unidadId,
    required String? subgrupoId,
  }) {
    return _run(
      () => _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'nombres': nombres.trim(),
          'apellidos': apellidos.trim(),
          'fecha_nacimiento': fechaNacimiento,
          'rol': rol,
          'unidad_id': unidadId,
          if (subgrupoId != null) 'subgrupo_id': subgrupoId,
        },
      ),
    );
  }

  Future<void> resendSignupCode({required String email}) {
    return _run(
      () => _client.auth.resend(email: email.trim(), type: OtpType.signup),
    );
  }

  Future<void> verifySignupCode({
    required String email,
    required String token,
  }) {
    return _run(() async {
      final response = await _client.auth.verifyOTP(
        email: email.trim(),
        token: token.trim(),
        type: OtpType.signup,
      );
      if (response.session == null) {
        throw const AppException('El código no es válido o expiró.');
      }
    });
  }

  Future<void> requestPasswordReset({required String email}) {
    return _run(() => _client.auth.resetPasswordForEmail(email.trim()));
  }

  Future<void> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) {
    return _run(() async {
      final response = await _client.auth.verifyOTP(
        email: email.trim(),
        token: token.trim(),
        type: OtpType.recovery,
      );
      if (response.session == null) {
        throw const AppException('El código no es válido o expiró.');
      }
      await _client.auth.updateUser(UserAttributes(password: newPassword));
      await _client.auth.signOut();
    });
  }

  Future<void> signOut() {
    return _run(() => _client.auth.signOut());
  }

  Future<void> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) {
    return _run(() async {
      // Reautenticar para verificar la contraseña actual.
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: currentPassword,
      );
      await _client.auth.updateUser(UserAttributes(password: newPassword));
    });
  }

  Future<T> _run<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(_timeout);
    } on AppException {
      rethrow;
    } on TimeoutException {
      throw const AppException(
        'La conexión tardó demasiado. Revisa tu internet e intenta de nuevo.',
      );
    } on AuthException catch (error) {
      throw AppException(_messageFor(error), code: error.code, cause: error);
    } on Exception catch (error) {
      throw AppException(
        'No pudimos conectar con el servidor. Revisa tu internet e intenta de nuevo.',
        cause: error,
      );
    }
  }

  String _messageFor(AuthException error) {
    switch (error.code) {
      case 'invalid_credentials':
        return 'Correo o contraseña incorrectos.';
      case 'email_not_confirmed':
        return 'Tu correo aún no está confirmado.';
      case 'user_not_found':
        return 'No existe una cuenta con ese correo.';
      case 'user_already_exists':
      case 'email_exists':
        return 'Ya existe una cuenta con ese correo.';
      case 'weak_password':
        return 'La contraseña es demasiado débil.';
      case 'same_password':
        return 'La nueva contraseña debe ser diferente a la actual.';
      case 'signup_disabled':
        return 'El registro de cuentas está deshabilitado.';
      case 'over_email_send_rate_limit':
        return 'Se enviaron demasiados correos. Espera unos minutos e intenta de nuevo.';
      case 'otp_expired':
        return 'El código expiró. Pide uno nuevo.';
      case 'invalid_otp':
      case 'otp_disabled':
        return 'El código no es válido. Revísalo e intenta de nuevo.';
      case 'validation_failed':
        return 'Revisa los datos ingresados.';
      default:
        return error.message;
    }
  }
}
