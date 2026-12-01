import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../domain/progreso.dart';
import 'requirement_tile.dart';

class GroupCard extends StatelessWidget {
  const GroupCard({
    super.key,
    required this.grupo,
    required this.onRequirementTap,
  });

  final ProgresoGrupo grupo;
  final void Function(String pruebaId) onRequirementTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = grupo.completo ? AppColors.verde : AppColors.gris;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    grupo.nombre,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (grupo.completo)
                  const Icon(Icons.check_circle, color: AppColors.verde)
                else
                  Icon(Icons.radio_button_unchecked, color: color),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                _Counter(
                  label: 'Total',
                  completados: grupo.completadosRequeridos,
                  total: grupo.totalRequeridos,
                  color: grupo.completo ? AppColors.verde : AppColors.gris,
                ),
                if (grupo.totalBasicos > 0)
                  _Counter(
                    label: 'Básicas',
                    completados: grupo.basicosCompletados,
                    total: grupo.totalBasicos,
                    color: AppColors.verde,
                  ),
                if (grupo.totalOpcionales > 0)
                  _Counter(
                    label: grupo.esElectivo ? 'Opcionales req.' : 'Opcionales',
                    completados:
                        grupo.esElectivo
                            ? (grupo.opcionalesCompletados > grupo.minimo
                                ? grupo.minimo
                                : grupo.opcionalesCompletados)
                            : grupo.opcionalesCompletados,
                    total:
                        grupo.esElectivo ? grupo.minimo : grupo.totalOpcionales,
                    color:
                        grupo.esElectivo &&
                                grupo.opcionalesCompletados >= grupo.minimo
                            ? AppColors.verde
                            : AppColors.gris,
                  ),
              ],
            ),
            const Divider(height: 18),
            ...grupo.pruebas.map(
              (prueba) => RequirementTile(
                prueba: prueba,
                completed: grupo.completadas.contains(prueba.id),
                onTap: () => onRequirementTap(prueba.id),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({
    required this.label,
    required this.completados,
    required this.total,
    required this.color,
  });

  final String label;
  final int completados;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '$completados/$total',
          style: Theme.of(context).textTheme.labelMedium,
        ),
      ],
    );
  }
}
