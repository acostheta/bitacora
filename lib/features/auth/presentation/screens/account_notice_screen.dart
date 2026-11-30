import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../providers/auth_providers.dart';

class AccountNoticeScreen extends ConsumerWidget {
  const AccountNoticeScreen({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.info_outline,
    this.showSignOut = true,
  });

  final String title;
  final String message;
  final IconData icon;
  final bool showSignOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 64, color: theme.colorScheme.primary),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                if (showSignOut) ...[
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed:
                        authState.isLoading
                            ? null
                            : () async {
                              await ref
                                  .read(authControllerProvider.notifier)
                                  .signOut();
                              if (!context.mounted) return;
                              final error =
                                  ref.read(authControllerProvider).error;
                              if (error != null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      AppException.from(error).message,
                                    ),
                                  ),
                                );
                              }
                            },
                    icon: const Icon(Icons.logout),
                    label: const Text('Cerrar sesión'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
