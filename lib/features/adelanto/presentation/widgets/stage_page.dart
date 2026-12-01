import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../domain/progreso.dart';
import 'group_card.dart';
import 'stage_insignia.dart';

class StagePage extends StatelessWidget {
  const StagePage({
    super.key,
    required this.progreso,
    required this.totalEtapas,
  });

  final ProgresoEtapa progreso;
  final int totalEtapas;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final etapa = progreso.etapa;
    final esMaxima = etapa.esMaximaInsignia;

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
                              'Etapa ${etapa.orden} de $totalEtapas',
                              style: theme.textTheme.labelMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              etapa.nombre,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (esMaxima) ...[
                              const SizedBox(height: 4),
                              Chip(
                                avatar: Icon(
                                  Icons.military_tech_outlined,
                                  size: 18,
                                  color: theme.colorScheme.primary,
                                ),
                                label: const Text('Máxima insignia'),
                                visualDensity: VisualDensity.compact,
                              ),
                            ],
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
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 16,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (esMaxima) ...[
                        Text(
                          'Pruebas ${progreso.requeridosCompletados}/${progreso.totalRequeridos}',
                          style: theme.textTheme.labelLarge,
                        ),
                        Text(
                          'Grupos ${progreso.gruposCompletos}/${progreso.grupos.length}',
                          style: theme.textTheme.labelLarge,
                        ),
                      ] else ...[
                        Text(
                          'Básicas ${progreso.basicosCompletados}/${progreso.totalBasicos}',
                          style: theme.textTheme.labelLarge,
                        ),
                        Text(
                          'Opcionales ${progreso.opcionalesCompletados}/${progreso.totalOpcionales}',
                          style: theme.textTheme.labelLarge,
                        ),
                      ],
                      if (progreso.completa)
                        const Chip(
                          avatar: Icon(
                            Icons.check_circle,
                            size: 18,
                            color: AppColors.verde,
                          ),
                          label: Text('Completa'),
                          visualDensity: VisualDensity.compact,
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
                context.push('/joven/prueba/$pruebaId');
              },
            ),
          ),
          if (esMaxima) ...[
            const SizedBox(height: 4),
            const _ExternalRequirementsCard(),
          ],
        ],
      ),
    );
  }
}

class _ExternalRequirementsCard extends StatelessWidget {
  const _ExternalRequirementsCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.verified_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Pruebas externas',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Además de estas pruebas, la máxima insignia exige:',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            const _ExternalItem('2 especialidades en nivel Oro'),
            const _ExternalItem('1 Línea Institucional de Servicio (LIS)'),
            const _ExternalItem('Actividades preprogramadas y cursos REME'),
            const SizedBox(height: 8),
            Text(
              'Estas pruebas se verifican fuera de Bitácora en esta versión.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _ExternalItem extends StatelessWidget {
  const _ExternalItem(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check,
            size: 16,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 6),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
