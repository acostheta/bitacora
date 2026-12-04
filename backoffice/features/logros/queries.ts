import "server-only";

import { createClient } from "@/lib/supabase/server";
import type { Etapa, IndicadorLogro, Rama } from "@/lib/types";
import {
  calcularLogros,
  resumenLogros,
  type LogroEtapaProgreso,
  type ResumenLogros,
} from "@/features/logros/domain";

export type LogrosJoven = {
  etapas: LogroEtapaProgreso[];
  resumen: ResumenLogros;
};

export async function getLogrosJoven(
  jovenId: string,
  rama: Rama | null,
): Promise<LogrosJoven> {
  if (!rama) {
    return {
      etapas: [],
      resumen: resumenLogros([]),
    };
  }

  const supabase = await createClient();

  const [{ data: etapasData, error: etapasError }, { data: indicadoresData, error: indicadoresError }, { data: logrosData, error: logrosError }] =
    await Promise.all([
      supabase
        .from("etapas")
        .select(
          "id, rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset, basicos_requeridos, opcionales_requeridos, personales_requeridos, created_at, updated_at",
        )
        .eq("rama", rama)
        .order("orden"),
      supabase
        .from("indicadores_logro")
        .select(
          "id, etapa_id, rama, area, area_orden, orden, descripcion, created_at, updated_at",
        )
        .eq("rama", rama)
        .order("area_orden")
        .order("orden"),
      supabase
        .from("logros_joven")
        .select("indicador_id")
        .eq("joven_id", jovenId),
    ]);

  if (etapasError) throw new Error(etapasError.message);
  if (indicadoresError) throw new Error(indicadoresError.message);
  if (logrosError) throw new Error(logrosError.message);

  const etapas = (etapasData ?? []) as Etapa[];
  const indicadores = (indicadoresData ?? []) as IndicadorLogro[];
  const completados = new Set(
    (logrosData ?? []).map((row) => row.indicador_id as string),
  );
  const progreso = calcularLogros(etapas, indicadores, completados);

  return {
    etapas: progreso,
    resumen: resumenLogros(progreso),
  };
}
