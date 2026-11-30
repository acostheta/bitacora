import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../data/models/user_profile_model.dart';
import '../providers/auth_providers.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombres;
  late final TextEditingController _apellidos;
  XFile? _avatar;
  Uint8List? _avatarBytes;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(currentProfileProvider).value;
    _nombres = TextEditingController(text: profile?.nombres ?? '');
    _apellidos = TextEditingController(text: profile?.apellidos ?? '');
  }

  @override
  void dispose() {
    _nombres.dispose();
    _apellidos.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1024,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _avatar = picked;
      _avatarBytes = bytes;
    });
  }

  Future<void> _save(UserProfileModel profile) async {
    if (!_formKey.currentState!.validate()) return;
    await ref
        .read(profileControllerProvider.notifier)
        .updateProfile(
          profile: profile,
          nombres: _nombres.text,
          apellidos: _apellidos.text,
          avatar: _avatar,
        );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).value;
    final controllerState = ref.watch(profileControllerProvider);
    final theme = Theme.of(context);

    ref.listen(profileControllerProvider, (previous, next) {
      if (next is AsyncData && previous is AsyncLoading) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Perfil actualizado.')));
        context.pop();
      }
      if (next is AsyncError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppException.from(next.error).message)),
        );
      }
    });

    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Editar perfil')),
        body: const Center(child: Text('No se encontró el perfil.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 52,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    backgroundImage:
                        _avatarBytes != null
                            ? MemoryImage(_avatarBytes!)
                            : (profile.avatarUrl != null &&
                                profile.avatarUrl!.isNotEmpty)
                            ? CachedNetworkImageProvider(profile.avatarUrl!)
                            : null,
                    child:
                        _avatarBytes == null &&
                                (profile.avatarUrl == null ||
                                    profile.avatarUrl!.isEmpty)
                            ? Text(
                              profile.iniciales,
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            )
                            : null,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Material(
                      color: theme.colorScheme.primary,
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Cambiar foto',
                        onPressed: _pickAvatar,
                        icon: Icon(
                          Icons.camera_alt_outlined,
                          color: theme.colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _nombres,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Nombres'),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Ingresa tus nombres.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _apellidos,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(labelText: 'Apellidos'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: profile.email,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Correo',
                helperText: 'El correo no se puede cambiar desde aquí.',
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.flag_outlined),
              title: const Text('Rama'),
              subtitle: Text(profile.rama?.label ?? 'Sin asignar'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed:
                  controllerState.isLoading ? null : () => _save(profile),
              child:
                  controllerState.isLoading
                      ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                      : const Text('Guardar cambios'),
            ),
          ],
        ),
      ),
    );
  }
}
