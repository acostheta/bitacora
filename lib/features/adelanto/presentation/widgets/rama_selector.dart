import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/constants/enums.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/rama_seleccionada_provider.dart';

class RamaSelector extends ConsumerWidget {
  const RamaSelector({super.key});

  static const _ramas = [
    RamaScout.manada,
    RamaScout.tropa,
    RamaScout.comunidad,
    RamaScout.clan,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seleccionada = ref.watch(ramaSeleccionadaProvider);
    final profile = ref.watch(currentProfileProvider).value;
    final esPropia = profile?.rama == seleccionada;

    final nota =
        profile == null
            ? 'Selecciona una rama para ver su catálogo.'
            : esPropia
            ? (seleccionada == RamaScout.comunidad
                ? 'Comunidad avanza con sus indicadores en Mis logros.'
                : 'Mi ruta mostrará el catálogo de ${seleccionada.label}.')
            : 'Vista previa de ${seleccionada.label} en solo lectura. Tu perfil es de ${profile.rama?.label ?? 'otra rama'}.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'Rama',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            Text('Vista previa', style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth =
                constraints.maxWidth < 720
                    ? (constraints.maxWidth - 8) / 2
                    : 180.0;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final rama in _ramas)
                  SizedBox(
                    width: cardWidth,
                    child: _RamaCard(
                      rama: rama,
                      selected: seleccionada == rama,
                      onTap:
                          () => ref
                              .read(ramaSeleccionadaProvider.notifier)
                              .seleccionar(rama),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 6),
        Text(nota, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _RamaCard extends StatelessWidget {
  const _RamaCard({
    required this.rama,
    required this.selected,
    required this.onTap,
  });

  final RamaScout rama;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unitColor = AppColors.colorForRama(rama);
    final softColor = AppColors.softForRama(rama);
    final accent =
        rama == RamaScout.manada ? const Color(0xFF7A4F00) : unitColor;
    final asset = _ramaAsset(rama);

    return Material(
      color: selected ? softColor : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? unitColor : const Color(0xFFE6E6E0),
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              ClipOval(
                child: SizedBox(
                  width: 54,
                  height: 54,
                  child: Image.asset(
                    asset,
                    fit: BoxFit.cover,
                    errorBuilder:
                        (_, __, ___) => ColoredBox(
                          color: softColor,
                          child: Icon(
                            Icons.groups_outlined,
                            color: unitColor,
                            size: 28,
                          ),
                        ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                rama.label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: selected ? accent : null,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Icon(
                selected ? Icons.check_circle : Icons.circle_outlined,
                size: 16,
                color: selected ? accent : AppColors.gris,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _ramaAsset(RamaScout rama) {
  switch (rama) {
    case RamaScout.manada:
      return 'assets/insignias/ramas/manada.png';
    case RamaScout.tropa:
      return 'assets/insignias/ramas/tropa.png';
    case RamaScout.comunidad:
      return 'assets/insignias/ramas/comunidad.png';
    case RamaScout.clan:
      return 'assets/insignias/ramas/clan.png';
  }
}
