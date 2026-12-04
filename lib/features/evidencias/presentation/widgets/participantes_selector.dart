import 'package:flutter/material.dart';

import '../../../../data/models/miembro_etiquetable_model.dart';

class ParticipantesSelector extends StatelessWidget {
  const ParticipantesSelector({
    super.key,
    required this.miembros,
    required this.seleccionados,
    required this.onChanged,
    required this.ayuda,
    this.cargando = false,
    this.error,
  });

  final List<MiembroEtiquetableModel> miembros;
  final Set<String> seleccionados;
  final ValueChanged<Set<String>> onChanged;
  final String ayuda;
  final bool cargando;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final elegidos =
        miembros
            .where((miembro) => seleccionados.contains(miembro.id))
            .toList();

    return Card(
      margin: const EdgeInsets.only(top: 18),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.group_add_outlined,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Compartir con mi grupo',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(ayuda, style: theme.textTheme.bodySmall),
            const SizedBox(height: 10),
            if (cargando)
              const LinearProgressIndicator()
            else if (error != null)
              Text(error!, style: TextStyle(color: theme.colorScheme.error))
            else if (miembros.isEmpty)
              Text(
                'No hay otros miembros disponibles para etiquetar.',
                style: theme.textTheme.bodySmall,
              )
            else ...[
              OutlinedButton.icon(
                onPressed: () => _abrirSelector(context),
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                label: Text(
                  elegidos.isEmpty
                      ? 'Etiquetar miembros'
                      : 'Etiquetar miembros (${elegidos.length})',
                ),
              ),
              if (elegidos.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final miembro in elegidos)
                      InputChip(
                        label: Text(miembro.nombreCompleto),
                        avatar: const Icon(Icons.person_outline, size: 16),
                        onDeleted:
                            () => onChanged(
                              {...seleccionados}..remove(miembro.id),
                            ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'La evidencia contará también para estas personas.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _abrirSelector(BuildContext context) async {
    final resultado = await showDialog<Set<String>>(
      context: context,
      builder:
          (context) =>
              _MiembrosDialog(miembros: miembros, seleccionados: seleccionados),
    );
    if (resultado != null) onChanged(resultado);
  }
}

class _MiembrosDialog extends StatefulWidget {
  const _MiembrosDialog({required this.miembros, required this.seleccionados});

  final List<MiembroEtiquetableModel> miembros;
  final Set<String> seleccionados;

  @override
  State<_MiembrosDialog> createState() => _MiembrosDialogState();
}

class _MiembrosDialogState extends State<_MiembrosDialog> {
  late final Set<String> _seleccionados = {...widget.seleccionados};
  String _busqueda = '';

  @override
  Widget build(BuildContext context) {
    final filtrados =
        widget.miembros
            .where(
              (miembro) =>
                  _busqueda.trim().isEmpty ||
                  miembro.nombreCompleto.toLowerCase().contains(
                    _busqueda.trim().toLowerCase(),
                  ),
            )
            .toList();

    final grupos = <String, List<MiembroEtiquetableModel>>{};
    for (final miembro in filtrados) {
      final nombreGrupo =
          miembro.esMiEquipo
              ? (miembro.subgrupoNombre ?? 'Mi equipo')
              : (miembro.unidadNombre ?? 'Mi unidad');
      grupos.putIfAbsent(nombreGrupo, () => []).add(miembro);
    }
    final nombresGrupos = grupos.keys.toList()..sort();

    return AlertDialog(
      title: const Text('Etiquetar miembros'),
      content: SizedBox(
        width: double.maxFinite,
        height: (MediaQuery.sizeOf(context).height * 0.6).clamp(240.0, 460.0),
        child: Column(
          children: [
            TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Buscar por nombre',
                isDense: true,
              ),
              onChanged: (value) => setState(() => _busqueda = value),
            ),
            const SizedBox(height: 8),
            Expanded(
              child:
                  filtrados.isEmpty
                      ? const Center(child: Text('No se encontraron miembros.'))
                      : ListView(
                        children: [
                          for (final nombreGrupo in nombresGrupos) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 10, 4, 4),
                              child: Text(
                                nombreGrupo,
                                style: Theme.of(
                                  context,
                                ).textTheme.labelLarge?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            for (final miembro in grupos[nombreGrupo]!)
                              CheckboxListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                value: _seleccionados.contains(miembro.id),
                                title: Text(miembro.nombreCompleto),
                                onChanged: (value) {
                                  setState(() {
                                    if (value == true) {
                                      _seleccionados.add(miembro.id);
                                    } else {
                                      _seleccionados.remove(miembro.id);
                                    }
                                  });
                                },
                              ),
                          ],
                        ],
                      ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_seleccionados),
          child: Text('Listo (${_seleccionados.length})'),
        ),
      ],
    );
  }
}
