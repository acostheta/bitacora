import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../core/constants/enums.dart';
import '../../../../data/models/prueba_model.dart';

class RequirementTile extends StatelessWidget {
  const RequirementTile({
    super.key,
    required this.prueba,
    required this.completed,
    required this.onTap,
  });

  final PruebaModel prueba;
  final bool completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = completed ? AppColors.verde : AppColors.gris;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                completed ? Icons.check_circle : Icons.radio_button_unchecked,
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    prueba.nombre,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: completed ? AppColors.verde : null,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    prueba.descripcion,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _TypeBadge(tipo: prueba.tipo),
          ],
        ),
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.tipo});

  final TipoPrueba tipo;

  @override
  Widget build(BuildContext context) {
    final esBasico = tipo == TipoPrueba.basico;
    final color =
        esBasico
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.outline;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        tipo.label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
