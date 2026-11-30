import 'package:supabase_flutter/supabase_flutter.dart';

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
      case 'weak_password':
        return 'La contraseña es demasiado débil.';
      case 'same_password':
        return 'La nueva contraseña debe ser diferente a la actual.';
      default:
        return error.message;
    }
  }
}
