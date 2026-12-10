import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/supabase/supabase_providers.dart';
import '../../../../data/models/unidad_registro_model.dart';
import '../../../../data/models/user_profile_model.dart';
import '../../data/auth_repository.dart';
import '../../data/profile_repository.dart';
import '../../data/registro_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(supabaseClientProvider)),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(supabaseClientProvider)),
);

final registroRepositoryProvider = Provider<RegistroRepository>(
  (ref) => RegistroRepository(ref.watch(supabaseClientProvider)),
);

final unidadesRegistroProvider = FutureProvider<List<UnidadRegistroModel>>(
  (ref) => ref.watch(registroRepositoryProvider).getUnidades(),
);

final authStateChangesProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

final currentSessionProvider = Provider<Session?>((ref) {
  final authState = ref.watch(authStateChangesProvider);
  return authState.value?.session ??
      ref.watch(supabaseClientProvider).auth.currentSession;
});

final currentProfileProvider = FutureProvider<UserProfileModel?>((ref) async {
  final session = ref.watch(currentSessionProvider);
  if (session == null) return null;
  return ref.watch(profileRepositoryProvider).getById(session.user.id);
});

class AuthController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> signIn({required String email, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(authRepositoryProvider)
          .signIn(email: email, password: password);
    });
  }

  Future<AuthResponse?> signUp({
    required String email,
    required String password,
    required String nombres,
    required String apellidos,
    required String fechaNacimiento,
    required String rol,
    required String unidadId,
    required String? subgrupoId,
  }) async {
    state = const AsyncLoading();
    AuthResponse? response;
    state = await AsyncValue.guard(() async {
      response = await ref
          .read(authRepositoryProvider)
          .signUp(
            email: email,
            password: password,
            nombres: nombres,
            apellidos: apellidos,
            fechaNacimiento: fechaNacimiento,
            rol: rol,
            unidadId: unidadId,
            subgrupoId: subgrupoId,
          );
    });
    return state.hasError ? null : response;
  }

  Future<bool> resendSignupCode({required String email}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(authRepositoryProvider).resendSignupCode(email: email),
    );
    return !state.hasError;
  }

  Future<bool> verifySignupCode({
    required String email,
    required String token,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(authRepositoryProvider)
          .verifySignupCode(email: email, token: token),
    );
    return !state.hasError;
  }

  Future<bool> requestPasswordReset({required String email}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(authRepositoryProvider).requestPasswordReset(email: email),
    );
    return !state.hasError;
  }

  Future<bool> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(authRepositoryProvider)
          .resetPassword(email: email, token: token, newPassword: newPassword),
    );
    return !state.hasError;
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).signOut();
    });
  }

  Future<void> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(authRepositoryProvider)
          .changePassword(
            email: email,
            currentPassword: currentPassword,
            newPassword: newPassword,
          );
    });
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
);

class ProfileController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> updateProfile({
    required UserProfileModel profile,
    required String nombres,
    required String apellidos,
    XFile? avatar,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(profileRepositoryProvider);
      var avatarUrl = profile.avatarUrl;

      if (avatar != null) {
        avatarUrl = await repository.uploadAvatar(
          userId: profile.id,
          file: avatar,
        );
      }

      await repository.updateBasicInfo(
        id: profile.id,
        nombres: nombres,
        apellidos: apellidos,
        avatarUrl: avatarUrl,
      );

      ref.invalidate(currentProfileProvider);
    });
  }
}

final profileControllerProvider =
    AsyncNotifierProvider<ProfileController, void>(ProfileController.new);
