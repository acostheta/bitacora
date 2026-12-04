import type { Etapa, IndicadorLogro } from "@/lib/types";

export type LogroAreaProgreso = {
  area: string;
  areaOrden: number;
  indicadores: IndicadorLogro[];
  completados: Set<string>;
  total: number;
  logrados: number;
  porcentaje: number;
  completa: boolean;
};

export type LogroEtapaProgreso = {
  etapa: Etapa;
  indicadores: IndicadorLogro[];
  areas: LogroAreaProgreso[];
  completados: Set<string>;
  total: number;
  logrados: number;
  porcentaje: number;
  completa: boolean;
};

export type ResumenLogros = {
  total: number;
  logrados: number;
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
  completados: Set<string>,
): LogroEtapaProgreso[] {
  const porEtapa = new Map<string, IndicadorLogro[]>();

  for (const indicador of indicadores) {
    const items = porEtapa.get(indicador.etapa_id) ?? [];
    items.push(indicador);
    porEtapa.set(indicador.etapa_id, items);
  }

  return [...etapas]
    .sort((a, b) => a.orden - b.orden)
    .map((etapa) => {
      const items = (porEtapa.get(etapa.id) ?? []).sort((a, b) => {
        const area = a.area_orden - b.area_orden;
        return area !== 0 ? area : a.orden - b.orden;
      });

      const areasMap = new Map<string, IndicadorLogro[]>();
      for (const item of items) {
        const list = areasMap.get(item.area) ?? [];
        list.push(item);
        areasMap.set(item.area, list);
      }

      const areas = Array.from(areasMap.entries())
        .map(([area, lista]) => {
          const ordenadas = [...lista].sort((a, b) => a.orden - b.orden);
          const logrados = ordenadas.filter((item) =>
            completados.has(item.id),
          ).length;

          return {
            area,
            areaOrden: ordenadas[0]?.area_orden ?? 0,
            indicadores: ordenadas,
            completados,
            total: ordenadas.length,
            logrados,
            porcentaje: porcentaje(logrados, ordenadas.length),
            completa:
              ordenadas.length > 0 && logrados === ordenadas.length,
          };
        })
        .sort((a, b) => a.areaOrden - b.areaOrden);

      const logrados = items.filter((item) => completados.has(item.id)).length;

      return {
        etapa,
        indicadores: items,
        areas,
        completados,
        total: items.length,
        logrados,
        porcentaje: porcentaje(logrados, items.length),
        completa: items.length > 0 && logrados === items.length,
      };
    });
}

export function resumenLogros(logros: LogroEtapaProgreso[]): ResumenLogros {
  const total = logros.reduce((sum, etapa) => sum + etapa.total, 0);
  const logrados = logros.reduce((sum, etapa) => sum + etapa.logrados, 0);

  return {
    total,
    logrados,
    totalEtapas: logros.length,
    etapasCompletas: logros.filter((etapa) => etapa.completa).length,
    etapaActual:
      logros.find((etapa) => !etapa.completa)?.etapa ??
      logros.at(-1)?.etapa ??
      null,
    porcentaje: porcentaje(logrados, total),
  };
}
