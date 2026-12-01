import type { ClanActividad, Etapa, Prueba, TipoPrueba } from "@/lib/types";

export type EvidenciaResumen = {
  id: string;
  prueba_id: string | null;
  clan_etapa_id: string | null;
  clan_actividad_id: string | null;
  clan_personal_id: string | null;
  media_tipo: "foto" | "video";
};

export type ProgresoPruebaItem = {
  id: string;
  nombre: string;
  tipo: TipoPrueba;
  completada: boolean;
  evidencias: number;
};

export type ProgresoGrupo = {
  nombre: string;
  grupoOrden: number;
  minimo: number;
  esElectivo: boolean;
  totalBasicos: number;
  basicosCompletados: number;
  totalOpcionales: number;
  opcionalesCompletados: number;
  totalRequeridos: number;
  completadosRequeridos: number;
  completo: boolean;
  pruebas: ProgresoPruebaItem[];
};

export type ProgresoEtapaEstandar = {
  etapa: Etapa;
  grupos: ProgresoGrupo[];
  totalBasicos: number;
  basicosCompletados: number;
  totalOpcionales: number;
  opcionalesCompletados: number;
  totalRequeridos: number;
  completadosRequeridos: number;
  gruposCompletos: number;
  completa: boolean;
  porcentaje: number;
};

export type ActividadCompletada = Pick<
  ClanActividad,
  "id" | "nombre" | "area" | "subarea" | "tipo"
>;

export type ProgresoEtapaClan = {
  etapa: Etapa;
  basicosCompletados: number;
  opcionalesCompletados: number;
  personalesCompletados: number;
  basicosRequeridos: number;
  opcionalesRequeridos: number;
  personalesRequeridos: number;
  totalRequeridos: number;
  completadosRequeridos: number;
  completa: boolean;
  porcentaje: number;
  actividadesCompletadas: ActividadCompletada[];
  personalesCompletadas: { id: string; nombre: string }[];
};

export type ResumenProgreso = {
  totalEtapas: number;
  etapasCompletas: number;
  etapaActual: Etapa | null;
  porcentaje: number;
  totalRequeridos: number;
  completadosRequeridos: number;
  evidencias: number;
};

function porcentaje(completados: number, total: number) {
  if (total <= 0) return 0;
  return Math.min(1, Math.max(0, completados / total));
}

/**
 * Equivalente a construirProgreso() de Flutter.
 * - mínimo del grupo = grupo_minimo de la primera prueba por orden
 * - requeridas = básicas + opcionales requeridas del grupo
 * - las opcionales completadas se topan al mínimo
 */
export function calcularProgresoEstandar(
  etapas: Etapa[],
  pruebas: Prueba[],
  evidencias: EvidenciaResumen[],
): ProgresoEtapaEstandar[] {
  const evidenciaPorPrueba = new Map<string, number>();
  for (const evidencia of evidencias) {
    if (!evidencia.prueba_id) continue;
    evidenciaPorPrueba.set(
      evidencia.prueba_id,
      (evidenciaPorPrueba.get(evidencia.prueba_id) ?? 0) + 1,
    );
  }

  return [...etapas]
    .sort((a, b) => a.orden - b.orden)
    .map((etapa) => {
      const pruebasEtapa = pruebas
        .filter((prueba) => prueba.etapa_id === etapa.id)
        .sort((a, b) => a.orden - b.orden);

      const gruposMap = new Map<string, Prueba[]>();
      for (const prueba of pruebasEtapa) {
        const items = gruposMap.get(prueba.grupo) ?? [];
        items.push(prueba);
        gruposMap.set(prueba.grupo, items);
      }

      const grupos: ProgresoGrupo[] = Array.from(gruposMap.entries())
        .map(([nombre, items]) => {
          const ordenadas = [...items].sort((a, b) => a.orden - b.orden);
          const primero = ordenadas[0];
          const minimo = primero?.grupo_minimo ?? 0;
          const esElectivo = minimo > 0;

          const totalBasicos = ordenadas.filter(
            (prueba) => prueba.tipo === "basico",
          ).length;
          const basicosCompletados = ordenadas.filter(
            (prueba) =>
              prueba.tipo === "basico" && evidenciaPorPrueba.has(prueba.id),
          ).length;
          const totalOpcionales = ordenadas.filter(
            (prueba) => prueba.tipo === "opcional",
          ).length;
          const opcionalesCompletados = ordenadas.filter(
            (prueba) =>
              prueba.tipo === "opcional" && evidenciaPorPrueba.has(prueba.id),
          ).length;

          const totalRequeridos = totalBasicos + (esElectivo ? minimo : 0);
          const completadosRequeridos =
            basicosCompletados +
            (esElectivo
              ? Math.min(opcionalesCompletados, minimo)
              : 0);

          const completo =
            !(totalBasicos === 0 && minimo === 0) &&
            basicosCompletados === totalBasicos &&
            opcionalesCompletados >= minimo;

          return {
            nombre,
            grupoOrden: primero?.grupo_orden ?? 0,
            minimo,
            esElectivo,
            totalBasicos,
            basicosCompletados,
            totalOpcionales,
            opcionalesCompletados,
            totalRequeridos,
            completadosRequeridos,
            completo,
            pruebas: ordenadas.map((prueba) => ({
              id: prueba.id,
              nombre: prueba.nombre,
              tipo: prueba.tipo,
              completada: evidenciaPorPrueba.has(prueba.id),
              evidencias: evidenciaPorPrueba.get(prueba.id) ?? 0,
            })),
          };
        })
        .sort((a, b) => a.grupoOrden - b.grupoOrden);

      const totalBasicos = grupos.reduce(
        (total, grupo) => total + grupo.totalBasicos,
        0,
      );
      const basicosCompletados = grupos.reduce(
        (total, grupo) => total + grupo.basicosCompletados,
        0,
      );
      const totalOpcionales = grupos.reduce(
        (total, grupo) => total + grupo.totalOpcionales,
        0,
      );
      const opcionalesCompletados = grupos.reduce(
        (total, grupo) => total + grupo.opcionalesCompletados,
        0,
      );
      const totalRequeridos = grupos.reduce(
        (total, grupo) => total + grupo.totalRequeridos,
        0,
      );
      const completadosRequeridos = grupos.reduce(
        (total, grupo) => total + grupo.completadosRequeridos,
        0,
      );

      return {
        etapa,
        grupos,
        totalBasicos,
        basicosCompletados,
        totalOpcionales,
        opcionalesCompletados,
        totalRequeridos,
        completadosRequeridos,
        gruposCompletos: grupos.filter((grupo) => grupo.completo).length,
        completa:
          grupos.length > 0 && grupos.every((grupo) => grupo.completo),
        porcentaje: porcentaje(completadosRequeridos, totalRequeridos),
      };
    });
}

/**
 * Equivalente a construirClanProgreso() de Flutter.
 * Cada actividad cuenta una vez aunque tenga varias evidencias.
 */
export function calcularProgresoClan(
  etapas: Etapa[],
  actividades: ClanActividad[],
  personales: { id: string; etapa_id: string; nombre: string }[],
  evidencias: EvidenciaResumen[],
): ProgresoEtapaClan[] {
  const evidenciasPorEtapa = new Map<string, EvidenciaResumen[]>();
  for (const evidencia of evidencias) {
    if (!evidencia.clan_etapa_id) continue;
    const items = evidenciasPorEtapa.get(evidencia.clan_etapa_id) ?? [];
    items.push(evidencia);
    evidenciasPorEtapa.set(evidencia.clan_etapa_id, items);
  }

  return [...etapas]
    .sort((a, b) => a.orden - b.orden)
    .map((etapa) => {
      const evs = evidenciasPorEtapa.get(etapa.id) ?? [];

      const actividadesIds = new Set(
        evs
          .map((evidencia) => evidencia.clan_actividad_id)
          .filter((id): id is string => Boolean(id)),
      );
      const personalesIds = new Set(
        evs
          .map((evidencia) => evidencia.clan_personal_id)
          .filter((id): id is string => Boolean(id)),
      );

      const actividadesCompletadas = actividades
        .filter((actividad) => actividadesIds.has(actividad.id))
        .map((actividad) => ({
          id: actividad.id,
          nombre: actividad.nombre,
          area: actividad.area,
          subarea: actividad.subarea,
          tipo: actividad.tipo,
        }));

      const basicosCompletados = actividadesCompletadas.filter(
        (actividad) => actividad.tipo === "basico",
      ).length;
      const opcionalesCompletados = actividadesCompletadas.filter(
        (actividad) => actividad.tipo === "opcional",
      ).length;

      const personalesCompletadas = personales
        .filter(
          (personal) =>
            personal.etapa_id === etapa.id && personalesIds.has(personal.id),
        )
        .map((personal) => ({ id: personal.id, nombre: personal.nombre }));

      const basicosRequeridos = etapa.basicos_requeridos ?? 0;
      const opcionalesRequeridos = etapa.opcionales_requeridos ?? 0;
      const personalesRequeridos = etapa.personales_requeridos ?? 0;
      const totalRequeridos =
        basicosRequeridos + opcionalesRequeridos + personalesRequeridos;
      const completadosRequeridos =
        Math.min(basicosCompletados, basicosRequeridos) +
        Math.min(opcionalesCompletados, opcionalesRequeridos) +
        Math.min(personalesCompletadas.length, personalesRequeridos);

      return {
        etapa,
        basicosCompletados,
        opcionalesCompletados,
        personalesCompletados: personalesCompletadas.length,
        basicosRequeridos,
        opcionalesRequeridos,
        personalesRequeridos,
        totalRequeridos,
        completadosRequeridos,
        completa:
          totalRequeridos > 0 &&
          basicosCompletados >= basicosRequeridos &&
          opcionalesCompletados >= opcionalesRequeridos &&
          personalesCompletadas.length >= personalesRequeridos,
        porcentaje: porcentaje(completadosRequeridos, totalRequeridos),
        actividadesCompletadas,
        personalesCompletadas,
      };
    });
}

export function resumenEstandar(
  etapas: ProgresoEtapaEstandar[],
  evidencias: EvidenciaResumen[],
): ResumenProgreso {
  const totalRequeridos = etapas.reduce(
    (total, etapa) => total + etapa.totalRequeridos,
    0,
  );
  const completadosRequeridos = etapas.reduce(
    (total, etapa) => total + etapa.completadosRequeridos,
    0,
  );

  return {
    totalEtapas: etapas.length,
    etapasCompletas: etapas.filter((etapa) => etapa.completa).length,
    etapaActual:
      etapas.find((etapa) => !etapa.completa)?.etapa ??
      etapas.at(-1)?.etapa ??
      null,
    porcentaje: porcentaje(completadosRequeridos, totalRequeridos),
    totalRequeridos,
    completadosRequeridos,
    evidencias: evidencias.length,
  };
}

export function resumenClan(
  etapas: ProgresoEtapaClan[],
  evidencias: EvidenciaResumen[],
): ResumenProgreso {
  const totalRequeridos = etapas.reduce(
    (total, etapa) => total + etapa.totalRequeridos,
    0,
  );
  const completadosRequeridos = etapas.reduce(
    (total, etapa) => total + etapa.completadosRequeridos,
    0,
  );

  return {
    totalEtapas: etapas.length,
    etapasCompletas: etapas.filter((etapa) => etapa.completa).length,
    etapaActual:
      etapas.find((etapa) => !etapa.completa)?.etapa ??
      etapas.at(-1)?.etapa ??
      null,
    porcentaje: porcentaje(completadosRequeridos, totalRequeridos),
    totalRequeridos,
    completadosRequeridos,
    evidencias: evidencias.length,
  };
}

export function avanceEtapa(etapa: { porcentaje: number }) {
  return Math.round(etapa.porcentaje * 100);
}
