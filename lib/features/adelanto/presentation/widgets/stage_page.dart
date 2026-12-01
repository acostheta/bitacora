import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../domain/progreso.dart';
import 'group_card.dart';
import 'stage_insignia.dart';

class StagePage extends StatelessWidget {
  const StagePage({super.key, required this.progreso});

  final ProgresoEtapa progreso;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final etapa = progreso.etapa;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StageInsignia(etapa: etapa),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Etapa ${etapa.orden} de 3',
                              style: theme.textTheme.labelMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              etapa.nombre,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (etapa.descripcion != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                etapa.descripcion!,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progreso.porcentaje,
                      minHeight: 8,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      color: AppColors.verde,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        'Básicos ${progreso.basicosCompletados}/${progreso.totalBasicos}',
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(width: 16),
                      Text(
                        'Opcionales ${progreso.opcionalesCompletados}/${progreso.totalOpcionales}',
                        style: theme.textTheme.labelLarge,
                      ),
                      const Spacer(),
                      if (progreso.completa)
                        const Chip(
                          avatar: Icon(
                            Icons.check_circle,
                            size: 18,
                            color: AppColors.verde,
                          ),
                          label: Text('Completa'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ...progreso.grupos.map(
            (grupo) => GroupCard(
              grupo: grupo,
              onRequirementTap: (pruebaId) {
                context.push('/joven/requisito/$pruebaId');
              },
            ),
          ),
        ],
      ),
    );
  }
}
