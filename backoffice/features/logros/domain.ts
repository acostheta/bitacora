import type { Etapa, IndicadorLogro } from "@/lib/types";

export type LogroIndicador = {
  indicador_id: string;
  etapa_id: string;
  fecha_meta: string | null;
  fecha_real: string | null;
};

export type IndicadorLogroEstado = {
  indicador: IndicadorLogro;
  fecha_meta: string | null;
  fecha_real: string | null;
  logrado: boolean;
};

export type LogroAreaProgreso = {
  area: string;
  areaOrden: number;
  indicadores: IndicadorLogroEstado[];
  total: number;
  logrados: number;
  porcentaje: number;
  completa: boolean;
};

export type LogroEtapaProgreso = {
  etapa: Etapa;
  meta: number;
  asignados: number;
  logrados: number;
  porcentaje: number;
  completa: boolean;
  areas: LogroAreaProgreso[];
  indicadores: IndicadorLogroEstado[];
};

export type ResumenLogros = {
  total: number;
  logrados: number;
  asignados: number;
  totalEtapas: number;
  etapasCompletas: number;
  etapaActual: Etapa | null;
  porcentaje: number;
};

function porcentaje(logrados: number, total: number) {
  if (total <= 0) return 0;
  return Math.min(1, Math.max(0, logrados / total));
}

export function calcularLogros(
  etapas: Etapa[],
  indicadores: IndicadorLogro[],
  logros: LogroIndicador[],
): LogroEtapaProgreso[] {
  const indicadorPorId = new Map(indicadores.map((item) => [item.id, item]));

  return [...etapas]
    .sort((a, b) => a.orden - b.orden)
    .map((etapa) => {
      const items = logros
        .filter((logro) => logro.etapa_id === etapa.id)
        .map((logro) => {
          const indicador = indicadorPorId.get(logro.indicador_id);
          if (!indicador) return null;
          return {
            indicador,
            fecha_meta: logro.fecha_meta,
            fecha_real: logro.fecha_real,
            logrado: Boolean(logro.fecha_real),
          } satisfies IndicadorLogroEstado;
        })
        .filter((item): item is IndicadorLogroEstado => Boolean(item))
        .sort((a, b) => {
          const area = a.indicador.area_orden - b.indicador.area_orden;
          return area !== 0 ? area : a.indicador.orden - b.indicador.orden;
        });

      const areasMap = new Map<string, IndicadorLogroEstado[]>();
      for (const item of items) {
        const list = areasMap.get(item.indicador.area) ?? [];
        list.push(item);
        areasMap.set(item.indicador.area, list);
      }

      const areas = Array.from(areasMap.entries())
        .map(([area, lista]) => {
          const logrados = lista.filter((item) => item.logrado).length;
          return {
            area,
            areaOrden: lista[0]?.indicador.area_orden ?? 0,
            indicadores: lista,
            total: lista.length,
            logrados,
            porcentaje: porcentaje(logrados, lista.length),
            completa: lista.length > 0 && logrados === lista.length,
          };
        })
        .sort((a, b) => a.areaOrden - b.areaOrden);

      const meta = etapa.indicadores_requeridos ?? 0;
      const logrados = items.filter((item) => item.logrado).length;

      return {
        etapa,
        meta,
        asignados: items.length,
        logrados,
        porcentaje: porcentaje(logrados, meta),
        completa: meta > 0 && logrados >= meta,
        areas,
        indicadores: items,
      };
    });
}

export function resumenLogros(logros: LogroEtapaProgreso[]): ResumenLogros {
  const total = logros.reduce((sum, etapa) => sum + etapa.meta, 0);
  const logrados = logros.reduce((sum, etapa) => sum + etapa.logrados, 0);
  const asignados = logros.reduce((sum, etapa) => sum + etapa.asignados, 0);

  return {
    total,
    logrados,
    asignados,
    totalEtapas: logros.length,
    etapasCompletas: logros.filter((etapa) => etapa.completa).length,
    etapaActual:
      logros.find((etapa) => !etapa.completa)?.etapa ??
      logros.at(-1)?.etapa ??
      null,
    porcentaje: porcentaje(logrados, total),
  };
}
