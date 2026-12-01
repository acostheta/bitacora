import 'dart:async';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';
import '../../../data/models/user_profile_model.dart';

class ProfileRepository {
  ProfileRepository(this._client);

  final SupabaseClient _client;

  static const _timeout = Duration(seconds: 15);

  Future<UserProfileModel?> getById(String id) async {
    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', id)
          .maybeSingle()
          .timeout(_timeout);
      return data == null ? null : UserProfileModel.fromJson(data);
    } on TimeoutException {
      throw const AppException(
        'No pudimos cargar tu perfil. Revisa tu internet e intenta de nuevo.',
      );
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudo cargar el perfil.',
        code: error.code,
        cause: error,
      );
    } on Exception catch (error) {
      throw AppException(
        'No pudimos conectar con el servidor. Revisa tu internet e intenta de nuevo.',
        cause: error,
      );
    }
  }

  Future<void> updateBasicInfo({
    required String id,
    required String nombres,
    required String apellidos,
    String? avatarUrl,
  }) async {
    try {
      await _client
          .from('profiles')
          .update({
            'nombres': nombres.trim(),
            'apellidos': apellidos.trim(),
            'avatar_url': avatarUrl,
          })
          .eq('id', id);
    } on PostgrestException catch (error) {
      throw AppException(
        'No se pudo actualizar el perfil.',
        code: error.code,
        cause: error,
      );
    }
  }

  Future<String> uploadAvatar({
    required String userId,
    required XFile file,
  }) async {
    try {
      final extension = _extensionOf(file.name);
      final contentType = _contentTypeOf(extension);
      final path = '$userId/avatar.$extension';
      final bytes = await file.readAsBytes();

      await _client.storage
          .from('avatars')
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(upsert: true, contentType: contentType),
          );

      return _client.storage.from('avatars').getPublicUrl(path);
    } on StorageException catch (error) {
      throw AppException(
        'No se pudo subir la foto de perfil.',
        code: error.statusCode,
        cause: error,
      );
    }
  }

  String _extensionOf(String name) {
    final parts = name.split('.');
    if (parts.length < 2) return 'jpg';
    final extension = parts.last.toLowerCase();
    return ['jpg', 'jpeg', 'png', 'webp'].contains(extension)
        ? extension
        : 'jpg';
  }

  String _contentTypeOf(String extension) {
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }
}
