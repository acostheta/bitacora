import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/logros_cupos.dart';

class CupoGrupoCard extends StatelessWidget {
  const CupoGrupoCard({super.key, required this.grupo, required this.onTap});

  final LogroCupoGrupo grupo;
  final void Function(LogroCupo cupo) onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    grupo.nombre,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${grupo.completados}/${grupo.requeridos}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: grupo.porcentaje,
                minHeight: 6,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final cupo in grupo.cupos)
                  _CupoSlot(cupo: cupo, onTap: () => onTap(cupo)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CupoSlot extends StatelessWidget {
  const _CupoSlot({required this.cupo, required this.onTap});

  final LogroCupo cupo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (!cupo.completado) {
      return Tooltip(
        message: 'Espacio por llenar',
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            width: 92,
            height: 84,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.colorScheme.outlineVariant,
                style: BorderStyle.solid,
              ),
            ),
            child: Center(
              child: Icon(
                Icons.add,
                size: 16,
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
          ),
        ),
      );
    }

    final color =
        cupo.adicional
            ? theme.colorScheme.surfaceContainerHighest
            : theme.colorScheme.primaryContainer;
    final foreground =
        cupo.adicional
            ? theme.colorScheme.onSurfaceVariant
            : theme.colorScheme.onPrimaryContainer;

    return Tooltip(
      message:
          '${cupo.titulo ?? 'Logro'}'
          '${cupo.fechaReal == null ? '' : ' · ${_fecha(cupo.fechaReal)}'}'
          '${cupo.evidencias > 0 ? ' · ${cupo.evidencias} evidencia(s)' : ''}',
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: 92,
          height: 84,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color:
                  cupo.adicional
                      ? theme.colorScheme.outlineVariant
                      : theme.colorScheme.primary,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                cupo.adicional ? Icons.add_circle_outline : Icons.check_circle,
                size: 18,
                color: foreground,
              ),
              const SizedBox(height: 4),
              Text(
                cupo.titulo ?? '',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: foreground,
                  fontSize: 10,
                  height: 1.15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (cupo.fechaReal != null) ...[
                const SizedBox(height: 2),
                Text(
                  _fecha(cupo.fechaReal),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: foreground,
                    fontSize: 9,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _fecha(DateTime? value) =>
      value == null ? '' : DateFormat('dd/MM/yy').format(value.toLocal());
}
