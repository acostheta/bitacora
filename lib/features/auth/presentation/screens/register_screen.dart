import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../data/models/unidad_registro_model.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_error_banner.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombresController = TextEditingController();
  final _apellidosController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  UnidadRegistroModel? _unidad;
  EquipoRegistroModel? _equipo;
  bool _unidadError = false;
  bool _equipoError = false;

  @override
  void dispose() {
    _nombresController.dispose();
    _apellidosController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_unidad == null) {
      setState(() => _unidadError = true);
      return;
    }
    final equipo = _equipo ?? _unidad!.equipoPorDefecto;
    if (equipo == null) {
      setState(() => _equipoError = true);
      return;
    }

    final response = await ref
        .read(authControllerProvider.notifier)
        .signUp(
          email: _emailController.text,
          password: _passwordController.text,
          nombres: _nombresController.text,
          apellidos: _apellidosController.text,
          unidadId: _unidad!.id,
          subgrupoId: equipo.id,
        );

    if (!mounted) return;
    if (response == null) return;

    final identities = response.user?.identities;
    if (identities != null && identities.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ese correo ya tiene una cuenta. Iniciá sesión o recuperá tu contraseña.',
          ),
        ),
      );
      context.go('/login');
      return;
    }

    final email = Uri.encodeQueryComponent(_emailController.text.trim());
    if (response.session == null) {
      context.push('/registro/verificar?email=$email');
    } else {
      context.go('/splash');
    }
  }

  String _iconoRama(RamaScout rama) {
    switch (rama) {
      case RamaScout.manada:
        return '🐺';
      case RamaScout.tropa:
        return '⚜️';
      case RamaScout.comunidad:
        return '🧭';
      case RamaScout.clan:
        return '🚣';
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final unidadesAsync = ref.watch(unidadesRegistroProvider);
    final theme = Theme.of(context);
    final error =
        authState.hasError ? AppException.from(authState.error!).message : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: _formKey,
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.person_add_alt_outlined,
                      size: 56,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Tu cuenta de Bitácora',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Regístrate con tu correo, elegí tu unidad y tu pequeño '
                      'equipo. Tu cuenta se activa al instante.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _nombresController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.givenName],
                      decoration: const InputDecoration(
                        labelText: 'Nombres',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Ingresa tus nombres.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _apellidosController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.familyName],
                      decoration: const InputDecoration(
                        labelText: 'Apellidos',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Ingresa tus apellidos.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Elige tu unidad',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    unidadesAsync.when(
                      loading:
                          () => const LinearProgressIndicator(minHeight: 2),
                      error: (error, _) {
                        final message =
                            AppException.from(error).message;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AuthErrorBanner(message: message),
                            const SizedBox(height: 4),
                            TextButton(
                              onPressed:
                                  () => ref.invalidate(
                                    unidadesRegistroProvider,
                                  ),
                              child: const Text('Reintentar'),
                            ),
                          ],
                        );
                      },
                      data: (unidades) {
                        if (unidades.isEmpty) {
                          return Text(
                            'No hay unidades disponibles. Contactá al administrador.',
                            style: TextStyle(
                              color: theme.colorScheme.error,
                              fontSize: 12,
                            ),
                          );
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children:
                                  unidades.map((unidad) {
                                    final seleccionada =
                                        _unidad?.id == unidad.id;
                                    return ChoiceChip(
                                      avatar: Text(
                                        _iconoRama(unidad.tipo),
                                      ),
                                      label: Text(
                                        '${unidad.nombre} · ${unidad.tipo.label}',
                                      ),
                                      selected: seleccionada,
                                      onSelected: (_) {
                                        setState(() {
                                          _unidad = unidad;
                                          _equipo =
                                              unidad.equipoPorDefecto;
                                          _unidadError = false;
                                          _equipoError = false;
                                        });
                                      },
                                    );
                                  }).toList(),
                            ),
                            if (_unidadError) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Elegí tu unidad para continuar.',
                                style: TextStyle(
                                  color: theme.colorScheme.error,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                            if (_unidad != null) ...[
                              const SizedBox(height: 16),
                              Text(
                                'Elige tu pequeño equipo',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children:
                                    _unidad!.equipos.map((equipo) {
                                      final seleccionado =
                                          _equipo?.id == equipo.id;
                                      return ChoiceChip(
                                        label: Text(
                                          equipo.esSinAsignar
                                              ? 'Sin asignar'
                                              : equipo.nombre,
                                        ),
                                        selected: seleccionado,
                                        onSelected: (_) {
                                          setState(() {
                                            _equipo = equipo;
                                            _equipoError = false;
                                          });
                                        },
                                      );
                                    }).toList(),
                              ),
                              if (_equipoError) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Elegí tu pequeño equipo para continuar.',
                                  style: TextStyle(
                                    color: theme.colorScheme.error,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ],
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'Correo',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        if (email.isEmpty) return 'Ingresa tu correo.';
                        if (!RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(email)) {
                          return 'Ingresa un correo válido.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip:
                              _obscurePassword
                                  ? 'Mostrar contraseña'
                                  : 'Ocultar contraseña',
                          onPressed:
                              () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Ingresa una contraseña.';
                        }
                        if (value.length < 8) {
                          return 'Usá al menos 8 caracteres.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _confirmController,
                      obscureText: _obscureConfirm,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.newPassword],
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'Repetir contraseña',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip:
                              _obscureConfirm
                                  ? 'Mostrar contraseña'
                                  : 'Ocultar contraseña',
                          onPressed:
                              () => setState(
                                () => _obscureConfirm = !_obscureConfirm,
                              ),
                          icon: Icon(
                            _obscureConfirm
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Repetí la contraseña.';
                        }
                        if (value != _passwordController.text) {
                          return 'Las contraseñas no coinciden.';
                        }
                        return null;
                      },
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 16),
                      AuthErrorBanner(message: error),
                    ],
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed:
                          authState.isLoading ||
                                  unidadesAsync.isLoading ||
                                  unidadesAsync.maybeWhen(
                                    data: (unidades) => unidades.isEmpty,
                                    orElse: () => true,
                                  )
                              ? null
                              : _submit,
                      icon:
                          authState.isLoading
                              ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                              : const Icon(Icons.person_add_alt_1),
                      label: const Text('Crear mi cuenta'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed:
                          authState.isLoading ? null : () => context.pop(),
                      child: const Text('Ya tengo cuenta'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
