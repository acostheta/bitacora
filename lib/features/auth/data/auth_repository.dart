import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/enums.dart';
import '../../../core/errors/app_exception.dart';

class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  Session? get currentSession => _client.auth.currentSession;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<void> signIn({required String email, required String password}) async {
    try {
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } on AuthException catch (error) {
      throw AppException(_messageFor(error), code: error.code, cause: error);
    }
  }

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String nombres,
    required String apellidos,
    required RamaScout rama,
  }) async {
    try {
      return await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'nombres': nombres.trim(),
          'apellidos': apellidos.trim(),
          'rama': rama.dbValue,
        },
      );
    } on AuthException catch (error) {
      throw AppException(_messageFor(error), code: error.code, cause: error);
    }
  }

  Future<void> resendSignupCode({required String email}) async {
    try {
      await _client.auth.resend(email: email.trim(), type: OtpType.signup);
    } on AuthException catch (error) {
      throw AppException(_messageFor(error), code: error.code, cause: error);
    }
  }

  Future<void> verifySignupCode({
    required String email,
    required String token,
  }) async {
    try {
      final response = await _client.auth.verifyOTP(
        email: email.trim(),
        token: token.trim(),
        type: OtpType.signup,
      );
      if (response.session == null) {
        throw const AppException('El código no es válido o expiró.');
      }
    } on AuthException catch (error) {
      throw AppException(_messageFor(error), code: error.code, cause: error);
    }
  }

  Future<void> requestPasswordReset({required String email}) async {
    try {
      await _client.auth.resetPasswordForEmail(email.trim());
    } on AuthException catch (error) {
      throw AppException(_messageFor(error), code: error.code, cause: error);
    }
  }

  Future<void> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    try {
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
    } on AuthException catch (error) {
      throw AppException(_messageFor(error), code: error.code, cause: error);
    }
  }

  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } on AuthException catch (error) {
      throw AppException(
        'No se pudo cerrar sesión. Intenta de nuevo.',
        code: error.code,
        cause: error,
      );
    }
  }

  Future<void> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      // Reautenticar para verificar la contraseña actual.
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: currentPassword,
      );
      await _client.auth.updateUser(UserAttributes(password: newPassword));
    } on AuthException catch (error) {
      throw AppException(_messageFor(error), code: error.code, cause: error);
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
        return 'El código expiró. Pedí uno nuevo.';
      case 'invalid_otp':
      case 'otp_disabled':
        return 'El código no es válido. Revisalo e intenta de nuevo.';
      case 'validation_failed':
        return 'Revisá los datos ingresados.';
      default:
        return error.message;
    }
  }
}
