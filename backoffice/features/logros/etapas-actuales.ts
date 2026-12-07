import "server-only";

import { createClient } from "@/lib/supabase/server";
import type { Etapa, Rama } from "@/lib/types";
import {
  listEtapasByRama,
  listIndicadoresByRama,
} from "@/features/catalogo/queries";
import {
  calcularLogros,
  resumenLogros,
  type LogroIndicador,
} from "@/features/logros/domain";

type LogroRow = LogroIndicador & { joven_id: string };

/**
 * Calcula la etapa actual de adelanto de cada joven en una sola tanda.
 * El catálogo (etapas e indicadores) sale de la caché compartida.
 */
export async function getEtapasActuales(
  jovenes: { id: string; rama: Rama | null }[],
): Promise<Map<string, Etapa | null>> {
  const resultado = new Map<string, Etapa | null>();
  const porRama = new Map<Rama, string[]>();

  for (const joven of jovenes) {
    resultado.set(joven.id, null);
    if (!joven.rama) continue;
    const lista = porRama.get(joven.rama) ?? [];
    lista.push(joven.id);
    porRama.set(joven.rama, lista);
  }

  const ramas = Array.from(porRama.keys());
  if (ramas.length === 0) return resultado;

  const ids = jovenes.map((joven) => joven.id);
  const supabase = await createClient();

  const [catalogos, { data: logrosData }] = await Promise.all([
    Promise.all(
      ramas.map(async (rama) => {
        const [etapas, indicadores] = await Promise.all([
          listEtapasByRama(rama),
          listIndicadoresByRama(rama),
        ]);
        return { rama, etapas, indicadores };
      }),
    ),
    supabase
      .from("logros_joven")
      .select("joven_id, indicador_id, etapa_id, fecha_meta, fecha_real")
      .in("joven_id", ids),
  ]);

  const logros = (logrosData ?? []) as LogroRow[];

  const logrosPorJoven = new Map<string, LogroIndicador[]>();
  for (const logro of logros) {
    const lista = logrosPorJoven.get(logro.joven_id) ?? [];
    lista.push(logro);
    logrosPorJoven.set(logro.joven_id, lista);
  }

  for (const { rama, etapas, indicadores } of catalogos) {
    const idsRama = porRama.get(rama) ?? ([] as string[]);

    for (const jovenId of idsRama) {
      const progreso = calcularLogros(
        etapas,
        indicadores,
        logrosPorJoven.get(jovenId) ?? [],
      );
      resultado.set(jovenId, resumenLogros(progreso).etapaActual);
    }
  }

  return resultado;
}
