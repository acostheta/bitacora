import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/constants/enums.dart';
import '../providers/rama_seleccionada_provider.dart';

class RamaSelector extends ConsumerWidget {
  const RamaSelector({super.key});

  static const _ramas = [RamaScout.manada, RamaScout.tropa, RamaScout.clan];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seleccionada = ref.watch(ramaSeleccionadaProvider);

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
        Row(
          children: [
            for (var i = 0; i < _ramas.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _RamaCard(
                  rama: _ramas[i],
                  selected: seleccionada == _ramas[i],
                  onTap:
                      () => ref
                          .read(ramaSeleccionadaProvider.notifier)
                          .seleccionar(_ramas[i]),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Mi ruta sigue mostrando Tropa. La conexión por rama se hará en el próximo paso.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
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
    final color = selected ? AppColors.verde : AppColors.gris;
    final icon = switch (rama) {
      RamaScout.manada => Icons.nature_people_outlined,
      RamaScout.tropa => Icons.explore_outlined,
      RamaScout.clan => Icons.local_fire_department_outlined,
      RamaScout.comunidad => Icons.groups_outlined,
    };

    return Material(
      color: selected ? AppColors.verdeClaro : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.verde : const Color(0xFFE6E6E0),
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 6),
              Text(
                rama.label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: selected ? AppColors.verde : null,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Icon(
                selected ? Icons.check_circle : Icons.circle_outlined,
                size: 16,
                color: color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
