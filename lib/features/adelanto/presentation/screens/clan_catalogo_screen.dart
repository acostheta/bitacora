import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../data/models/clan_actividad_model.dart';
import '../../../../data/models/clan_actividad_personal_model.dart';
import '../../../../data/models/clan_meta_model.dart';
import '../../../../data/models/etapa_model.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../logros/presentation/providers/logros_providers.dart';
import '../../domain/clan_progreso.dart';
import '../providers/adelanto_providers.dart';
import '../providers/clan_providers.dart';

class ClanCatalogoScreen extends ConsumerStatefulWidget {
  const ClanCatalogoScreen({super.key});

  @override
  ConsumerState<ClanCatalogoScreen> createState() => _ClanCatalogoScreenState();
}

class _ClanCatalogoScreenState extends ConsumerState<ClanCatalogoScreen> {
  String? _areaSeleccionada;
  String? _etapaSeleccionadaId;

  @override
  Widget build(BuildContext context) {
    final etapasAsync = ref.watch(clanEtapasProvider);
    final progresoAsync = ref.watch(clanProgresoProvider);
    final actividadesAsync = ref.watch(clanActividadesProvider);
    final personalesAsync = ref.watch(clanPersonalesJovenProvider);
    final evidenciasAsync = ref.watch(clanEvidenciasJovenProvider);
    final metasAsync = ref.watch(clanMetasJovenProvider);
    final profile = ref.watch(currentProfileProvider).value;

    final error = _primerError([
      etapasAsync,
      progresoAsync,
      actividadesAsync,
      personalesAsync,
      evidenciasAsync,
      metasAsync,
    ]);

    if (error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mi ruta · Adelanto Básico')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(AppException.from(error).message),
          ),
        ),
      );
    }

    if (!etapasAsync.hasValue ||
        !progresoAsync.hasValue ||
        !actividadesAsync.hasValue ||
        !personalesAsync.hasValue ||
        !evidenciasAsync.hasValue ||
        !metasAsync.hasValue) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mi ruta · Adelanto Básico')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final etapas = etapasAsync.value!;
    final progreso = progresoAsync.value!;
    final actividades = actividadesAsync.value!;
    final personales = personalesAsync.value!;
    final evidencias = evidenciasAsync.value!;
    final metas = metasAsync.value!;

    if (etapas.isEmpty || actividades.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mi ruta · Adelanto Básico')),
        body: const Center(
          child: Text('El catálogo de Clan todavía está vacío.'),
        ),
      );
    }

    final actual = etapaClanActual(progreso);
    final etapaSeleccionada =
        _buscarProgreso(progreso, _etapaSeleccionadaId) ??
        actual ??
        progreso.first;
    final etapa = etapaSeleccionada.etapa;
    final esActual = actual?.etapa.id == etapa.id;

    final evidenciasEtapa =
        evidencias
            .where((evidencia) => evidencia.clanEtapaId == etapa.id)
            .toList();
    final actividadesCompletadas = <String>{
      for (final evidencia in evidenciasEtapa)
        if (evidencia.clanActividadId != null) evidencia.clanActividadId!,
    };
    final personalesCompletadas = <String>{
      for (final evidencia in evidenciasEtapa)
        if (evidencia.clanPersonalId != null) evidencia.clanPersonalId!,
    };
    final pruebasActividad = <String, int>{};
    final pruebasPersonal = <String, int>{};
    final fechasActividad = <String, DateTime>{};
    final fechasPersonal = <String, DateTime>{};
    for (final evidencia in evidenciasEtapa) {
      final fecha = evidencia.createdAt;
      if (evidencia.clanActividadId != null) {
        final id = evidencia.clanActividadId!;
        pruebasActividad.update(id, (value) => value + 1, ifAbsent: () => 1);
        if (fecha != null) {
          final actual = fechasActividad[id];
          if (actual == null || fecha.isBefore(actual)) {
            fechasActividad[id] = fecha;
          }
        }
      }
      if (evidencia.clanPersonalId != null) {
        final id = evidencia.clanPersonalId!;
        pruebasPersonal.update(id, (value) => value + 1, ifAbsent: () => 1);
        if (fecha != null) {
          final actual = fechasPersonal[id];
          if (actual == null || fecha.isBefore(actual)) {
            fechasPersonal[id] = fecha;
          }
        }
      }
    }

    final metaActividad = <String, ClanMetaModel>{};
    final metaPersonal = <String, ClanMetaModel>{};
    for (final meta in metas) {
      if (meta.etapaId != etapa.id) continue;
      if (meta.actividadId != null) {
        metaActividad[meta.actividadId!] = meta;
      }
      if (meta.personalId != null) {
        metaPersonal[meta.personalId!] = meta;
      }
    }

    final areas = <String>[];
    for (final actividad in actividades) {
      if (!areas.contains(actividad.area)) {
        areas.add(actividad.area);
      }
    }
    final area = _areaSeleccionada ?? areas.first;
    final filtradas =
        actividades.where((actividad) => actividad.area == area).toList();
    final subareas = <String>[];
    for (final actividad in filtradas) {
      if (!subareas.contains(actividad.subarea)) {
        subareas.add(actividad.subarea);
      }
    }

    final personalesEtapa =
        personales.where((personal) => personal.etapaId == etapa.id).toList()
          ..sort((a, b) {
            final fa = a.createdAt;
            final fb = b.createdAt;
            if (fa == null || fb == null) return 0;
            return fa.compareTo(fb);
          });

    final puedeEditar =
        profile?.rol == RolUsuario.joven && profile?.rama == RamaScout.clan;

    return Scaffold(
      appBar: AppBar(title: const Text('Mi ruta · Adelanto Básico')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _IntroCard(
            etapas: etapas.length,
            actividades: actividades.length,
            subareas: actividades.map((item) => item.subarea).toSet().length,
          ),
          if (!puedeEditar) ...[
            const SizedBox(height: 8),
            const Card(
              child: ListTile(
                leading: Icon(Icons.lock_outline),
                title: Text('Solo lectura'),
                subtitle: Text(
                  'Tu perfil pertenece a otra rama. Puedes explorar el catálogo, '
                  'pero no registrar evidencias.',
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          _EtapaActualCard(progreso: etapaSeleccionada, esActual: esActual),
          const SizedBox(height: 12),
          SizedBox(
            height: 150,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: progreso.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final item = progreso[index];
                return _EtapaCard(
                  progreso: item,
                  seleccionada: item.etapa.id == etapa.id,
                  onTap:
                      () =>
                          setState(() => _etapaSeleccionadaId = item.etapa.id),
                );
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
                items.where((actividad) => actividad.esOpcional).toList();
            final completadas =
                items
                    .where(
                      (actividad) =>
                          actividadesCompletadas.contains(actividad.id),
                    )
                    .length;
            return _SubareaCard(
              subarea: subarea,
              basicas: basicas,
              opcionales: opcionales,
              completadas: completadas,
              actividadesCompletadas: actividadesCompletadas,
              metasActividad: metaActividad,
              pruebasActividad: pruebasActividad,
              fechasActividad: fechasActividad,
              onActividad:
                  (actividad) => context.push(
                    '/joven/clan/${etapa.id}/actividad/${actividad.id}',
                  ),
            );
          }),
          if (etapa.personalesRequeridos > 0) ...[
            const SizedBox(height: 8),
            _PersonalSection(
              etapa: etapa,
              personales: personalesEtapa,
              completadas: personalesCompletadas,
              metasPersonal: metaPersonal,
              pruebasPersonal: pruebasPersonal,
              fechasPersonal: fechasPersonal,
              puedeEditar: puedeEditar,
              onPersonal:
                  (personal) => context.push(
                    '/joven/clan/${etapa.id}/personal/${personal.id}',
                  ),
              onCrear:
                  () => context.push('/joven/clan/${etapa.id}/personal/nueva'),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'El catálogo es compartido: cada etapa elige una cantidad distinta de actividades. '
            'Las actividades personales solo aplican a Fundador y Rover Ciudadano.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  ClanProgresoEtapa? _buscarProgreso(
    List<ClanProgresoEtapa> progreso,
    String? etapaId,
  ) {
    if (etapaId == null) return null;
    for (final item in progreso) {
      if (item.etapa.id == etapaId) return item;
    }
    return null;
  }

  Object? _primerError(List<AsyncValue<Object?>> values) {
    for (final value in values) {
      if (value.hasError) return value.error;
    }
    return null;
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
                    'Elige una etapa para ver tu progreso y las actividades.',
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

class _EtapaActualCard extends StatelessWidget {
  const _EtapaActualCard({required this.progreso, required this.esActual});

  final ClanProgresoEtapa progreso;
  final bool esActual;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        esActual ? 'Etapa actual' : 'Vista de etapa',
                        style: theme.textTheme.labelMedium,
                      ),
                      Text(
                        progreso.etapa.nombre,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (progreso.etapa.esMaximaInsignia)
                  Icon(
                    Icons.military_tech_outlined,
                    color: theme.colorScheme.primary,
                  ),
                if (progreso.completa)
                  Icon(Icons.check_circle, color: theme.colorScheme.primary),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Básicas ${progreso.basicosValidos}/${progreso.basicosRequeridos} · '
              'Opcionales ${progreso.opcionalesValidos}/${progreso.opcionalesRequeridos}'
              '${progreso.personalesRequeridos > 0 ? ' · Personales ${progreso.personalesValidos}/${progreso.personalesRequeridos}' : ''}',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progreso.porcentaje,
                minHeight: 8,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                color: theme.colorScheme.primary,
              ),
            ),
            if (progreso.completa) ...[
              const SizedBox(height: 8),
              Text(
                'Etapa completa. ¡Buen trabajo!',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EtapaCard extends StatelessWidget {
  const _EtapaCard({
    required this.progreso,
    required this.seleccionada,
    required this.onTap,
  });

  final ClanProgresoEtapa progreso;
  final bool seleccionada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 200,
      child: Card(
        margin: EdgeInsets.zero,
        color: seleccionada ? theme.colorScheme.primaryContainer : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color:
                seleccionada
                    ? theme.colorScheme.primary
                    : const Color(0xFFE6E6E0),
            width: seleccionada ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        progreso.etapa.nombre,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (progreso.completa)
                      Icon(
                        Icons.check_circle,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                  ],
                ),
                const Spacer(),
                Text(
                  'B ${progreso.basicosValidos}/${progreso.basicosRequeridos}',
                  style: theme.textTheme.bodySmall,
                ),
                Text(
                  'O ${progreso.opcionalesValidos}/${progreso.opcionalesRequeridos}',
                  style: theme.textTheme.bodySmall,
                ),
                if (progreso.personalesRequeridos > 0)
                  Text(
                    'P ${progreso.personalesValidos}/${progreso.personalesRequeridos}',
                    style: theme.textTheme.bodySmall,
                  ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progreso.porcentaje,
                    minHeight: 5,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SubareaCard extends StatelessWidget {
  const _SubareaCard({
    required this.subarea,
    required this.basicas,
    required this.opcionales,
    required this.completadas,
    required this.actividadesCompletadas,
    required this.metasActividad,
    required this.pruebasActividad,
    required this.fechasActividad,
    required this.onActividad,
  });

  final String subarea;
  final List<ClanActividadModel> basicas;
  final List<ClanActividadModel> opcionales;
  final int completadas;
  final Set<String> actividadesCompletadas;
  final Map<String, ClanMetaModel> metasActividad;
  final Map<String, int> pruebasActividad;
  final Map<String, DateTime> fechasActividad;
  final void Function(ClanActividadModel actividad) onActividad;

  @override
  Widget build(BuildContext context) {
    final items = [...basicas, ...opcionales]
      ..sort((a, b) => a.orden.compareTo(b.orden));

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
          '${basicas.length} básicas · ${opcionales.length} opcionales'
          '${completadas > 0 ? ' · $completadas completadas' : ''}',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final actividad in items)
            _ActividadTile(
              actividad: actividad,
              completada: actividadesCompletadas.contains(actividad.id),
              meta: metasActividad[actividad.id],
              pruebas: pruebasActividad[actividad.id] ?? 0,
              fechaEvidencia: fechasActividad[actividad.id],
              onTap: () => onActividad(actividad),
            ),
        ],
      ),
    );
  }
}

class _ActividadTile extends StatelessWidget {
  const _ActividadTile({
    required this.actividad,
    required this.completada,
    required this.meta,
    required this.pruebas,
    required this.fechaEvidencia,
    required this.onTap,
  });

  final ClanActividadModel actividad;
  final bool completada;
  final ClanMetaModel? meta;
  final int pruebas;
  final DateTime? fechaEvidencia;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        completada ? Icons.check_circle : Icons.circle_outlined,
        size: 20,
        color:
            completada ? theme.colorScheme.primary : theme.colorScheme.outline,
      ),
      title: Text(actividad.descripcion),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${actividad.tipo.label} · ${completada ? 'Completada' : 'Pendiente'}'
            '${pruebas > 0 ? ' · $pruebas prueba(s)' : ''}',
          ),
          Text(
            'Meta: ${_fechaMeta(meta?.fechaMeta)} · Real: ${_fechaReal(meta?.fechaReal ?? fechaEvidencia)}',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

class _PersonalSection extends StatelessWidget {
  const _PersonalSection({
    required this.etapa,
    required this.personales,
    required this.completadas,
    required this.metasPersonal,
    required this.pruebasPersonal,
    required this.fechasPersonal,
    required this.puedeEditar,
    required this.onPersonal,
    required this.onCrear,
  });

  final EtapaModel etapa;
  final List<ClanActividadPersonalModel> personales;
  final Set<String> completadas;
  final Map<String, ClanMetaModel> metasPersonal;
  final Map<String, int> pruebasPersonal;
  final Map<String, DateTime> fechasPersonal;
  final bool puedeEditar;
  final void Function(ClanActividadPersonalModel personal) onPersonal;
  final VoidCallback onCrear;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.auto_awesome_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Actividades personales',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${completadas.length}/${etapa.personalesRequeridos}',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Actividades de tu propia creación para esta etapa.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (personales.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Todavía no creaste actividades personales.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              )
            else
              for (final personal in personales)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    completadas.contains(personal.id)
                        ? Icons.check_circle
                        : Icons.circle_outlined,
                    size: 20,
                    color:
                        completadas.contains(personal.id)
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.outline,
                  ),
                  title: Text(personal.nombre),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        completadas.contains(personal.id)
                            ? 'Completada'
                            : 'Pendiente de evidencia',
                      ),
                      Text(
                        'Meta: ${_fechaMeta(metasPersonal[personal.id]?.fechaMeta)}'
                        ' · Real: ${_fechaReal(metasPersonal[personal.id]?.fechaReal ?? fechasPersonal[personal.id])}'
                        '${(pruebasPersonal[personal.id] ?? 0) > 0 ? ' · ${pruebasPersonal[personal.id]} prueba(s)' : ''}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => onPersonal(personal),
                ),
            if (puedeEditar) ...[
              const SizedBox(height: 4),
              FilledButton.icon(
                onPressed: onCrear,
                icon: const Icon(Icons.add),
                label: const Text('Crear actividad personal'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _fechaMeta(DateTime? value) =>
    value == null ? 'Sin fecha' : DateFormat('dd/MM/yyyy').format(value);

String _fechaReal(DateTime? value) =>
    value == null ? 'Pendiente' : DateFormat('dd/MM/yyyy').format(value);
