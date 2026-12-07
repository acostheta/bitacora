import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../providers/adelanto_providers.dart';
import '../providers/rama_seleccionada_provider.dart';
import '../widgets/stage_page.dart';
import 'clan_catalogo_screen.dart';

class MiRutaScreen extends ConsumerStatefulWidget {
  const MiRutaScreen({super.key});

  @override
  ConsumerState<MiRutaScreen> createState() => _MiRutaScreenState();
}

class _MiRutaScreenState extends ConsumerState<MiRutaScreen> {
  PageController _controller = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int page, int total) {
    if (page < 0 || page >= total) return;
    _controller.animateToPage(
      page,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(ramaSeleccionadaProvider, (previous, next) {
      if (previous != next) {
        final anterior = _controller;
        setState(() {
          _controller = PageController();
          _currentPage = 0;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          anterior.dispose();
        });
      }
    });

    final rama = ref.watch(ramaSeleccionadaProvider);
    if (rama == RamaScout.clan) {
      return const ClanCatalogoScreen();
    }
    if (rama == RamaScout.comunidad) {
      return const _ComunidadRutaScreen();
    }

    final progresoAsync = ref.watch(progresoRamaProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mi ruta · Adelanto Básico')),
      body: progresoAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (error, _) => _RutaError(
              message: AppException.from(error).message,
              onRetry: () => ref.invalidate(progresoRamaProvider),
            ),
        data: (etapas) {
          if (etapas.isEmpty) {
            final rama = ref.read(ramaSeleccionadaProvider);
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.hourglass_empty,
                      size: 48,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${rama.label} todavía no tiene catálogo cargado.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            );
          }

          final current = _currentPage.clamp(0, etapas.length - 1);

          return Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    PageView.builder(
                      controller: _controller,
                      itemCount: etapas.length,
                      onPageChanged: (index) {
                        setState(() => _currentPage = index);
                      },
                      itemBuilder: (context, index) {
                        return StagePage(
                          progreso: etapas[index],
                          totalEtapas: etapas.length,
                        );
                      },
                    ),
                    if (current > 0)
                      Positioned(
                        left: 4,
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: IconButton.filledTonal(
                            tooltip: 'Etapa anterior',
                            onPressed: () => _goTo(current - 1, etapas.length),
                            icon: const Icon(Icons.chevron_left),
                          ),
                        ),
                      ),
                    if (current < etapas.length - 1)
                      Positioned(
                        right: 4,
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: IconButton.filledTonal(
                            tooltip: 'Etapa siguiente',
                            onPressed: () => _goTo(current + 1, etapas.length),
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              _PageDots(count: etapas.length, index: current),
              const SizedBox(height: 10),
            ],
          );
        },
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final selected = i == index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: selected ? 22 : 8,
          height: 8,
          decoration: BoxDecoration(
            color:
                selected
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.outlineVariant,
            borderRadius: BorderRadius.circular(8),
          ),
        );
      }),
    );
  }
}

class _RutaError extends StatelessWidget {
  const _RutaError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('Reintentar')),
          ],
        ),
      ),
    );
  }
}

class _ComunidadRutaScreen extends StatelessWidget {
  const _ComunidadRutaScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Mi ruta · Adelanto Básico')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.explore_outlined,
                      size: 56,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Comunidad',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Comunidad no tiene pruebas de Adelanto Básico. '
                      'Tu avance se gestiona en Mis logros con los indicadores de logro.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: () => context.go('/joven/logros'),
                      icon: const Icon(Icons.emoji_events_outlined),
                      label: const Text('Ir a Mis logros'),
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
