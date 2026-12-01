import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../data/models/clan_actividad_model.dart';
import '../../../../data/models/etapa_model.dart';
import '../providers/adelanto_providers.dart';

class ClanCatalogoScreen extends ConsumerStatefulWidget {
  const ClanCatalogoScreen({super.key});

  @override
  ConsumerState<ClanCatalogoScreen> createState() => _ClanCatalogoScreenState();
}

class _ClanCatalogoScreenState extends ConsumerState<ClanCatalogoScreen> {
  String? _areaSeleccionada;

  @override
  Widget build(BuildContext context) {
    final etapasAsync = ref.watch(etapasRamaProvider);
    final actividadesAsync = ref.watch(clanActividadesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mi ruta · Clan')),
      body: etapasAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (error, _) => Center(child: Text(AppException.from(error).message)),
        data: (etapas) {
          return actividadesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error:
                (error, _) =>
                    Center(child: Text(AppException.from(error).message)),
            data: (actividades) {
              if (actividades.isEmpty) {
                return const Center(
                  child: Text('El catálogo de Clan todavía está vacío.'),
                );
              }

              final areas = <String>[];
              for (final actividad in actividades) {
                if (!areas.contains(actividad.area)) {
                  areas.add(actividad.area);
                }
              }
              final area = _areaSeleccionada ?? areas.first;
              final filtradas =
                  actividades
                      .where((actividad) => actividad.area == area)
                      .toList();
              final subareas = <String>[];
              for (final actividad in filtradas) {
                if (!subareas.contains(actividad.subarea)) {
                  subareas.add(actividad.subarea);
                }
              }
              final totalSubareas =
                  actividades
                      .map((actividad) => actividad.subarea)
                      .toSet()
                      .length;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _IntroCard(
                    etapas: etapas.length,
                    actividades: actividades.length,
                    subareas: totalSubareas,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 132,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: etapas.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        return _EtapaCuotaCard(etapa: etapas[index]);
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children:
                        areas
                            .map(
                              (nombre) => ChoiceChip(
                                label: Text(nombre),
                                selected: nombre == area,
                                onSelected: (_) {
                                  setState(() => _areaSeleccionada = nombre);
                                },
                              ),
                            )
                            .toList(),
                  ),
                  const SizedBox(height: 10),
                  ...subareas.map((subarea) {
                    final items =
                        filtradas
                            .where((actividad) => actividad.subarea == subarea)
                            .toList()
                          ..sort((a, b) => a.orden.compareTo(b.orden));
                    final basicas =
                        items.where((actividad) => actividad.esBasico).toList();
                    final opcionales =
                        items
                            .where((actividad) => actividad.esOpcional)
                            .toList();
                    return _SubareaCard(
                      subarea: subarea,
                      basicas: basicas,
                      opcionales: opcionales,
                    );
                  }),
                  const SizedBox(height: 12),
                  Text(
                    'El catálogo es compartido: cada etapa elige una cantidad distinta de actividades. '
                    'La carga de evidencias de Clan se habilitará en una próxima iteración.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _IntroCard extends StatelessWidget {
  const _IntroCard({
    required this.etapas,
    required this.actividades,
    required this.subareas,
  });

  final int etapas;
  final int actividades;
  final int subareas;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.explore_outlined,
              size: 32,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Catálogo compartido de Clan',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$etapas etapas · $subareas subáreas · $actividades actividades. '
                    'Cada etapa define cuántas básicas y opcionales debe elegir.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EtapaCuotaCard extends StatelessWidget {
  const _EtapaCuotaCard({required this.etapa});

  final EtapaModel etapa;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 220,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      etapa.nombre,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (etapa.esMaximaInsignia)
                    Icon(
                      Icons.military_tech_outlined,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              _Cuota(label: 'Básicas', value: etapa.basicosRequeridos),
              _Cuota(label: 'Opcionales', value: etapa.opcionalesRequeridos),
              if (etapa.personalesRequeridos > 0)
                _Cuota(label: 'Personales', value: etapa.personalesRequeridos),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cuota extends StatelessWidget {
  const _Cuota({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Text('$label: $value', style: Theme.of(context).textTheme.bodySmall);
  }
}

class _SubareaCard extends StatelessWidget {
  const _SubareaCard({
    required this.subarea,
    required this.basicas,
    required this.opcionales,
  });

  final String subarea;
  final List<ClanActividadModel> basicas;
  final List<ClanActividadModel> opcionales;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        title: Text(
          subarea,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${basicas.length} básicas · ${opcionales.length} opcionales',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ActividadesSeccion(titulo: 'Básicas', items: basicas),
          _ActividadesSeccion(titulo: 'Opcionales', items: opcionales),
        ],
      ),
    );
  }
}

class _ActividadesSeccion extends StatelessWidget {
  const _ActividadesSeccion({required this.titulo, required this.items});

  final String titulo;
  final List<ClanActividadModel> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text(
            titulo,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        ...items.map(
          (actividad) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Icon(
                    Icons.circle,
                    size: 7,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    actividad.descripcion,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
