import "server-only";

import { unstable_cache } from "next/cache";

import { createAdminClient } from "@/lib/supabase/admin";
import { createClient } from "@/lib/supabase/server";
import type {
  ClanActividad,
  Etapa,
  IndicadorLogro,
  Prueba,
  RamaCatalogo,
} from "@/lib/types";

export type CatalogSummary = {
  rama: RamaCatalogo;
  etapas: number;
  pruebas: number;
  actividades: number;
  indicadores: number;
};

async function getCatalogSummaryImpl(): Promise<CatalogSummary[]> {
  const supabase = createAdminClient();

  const [{ data: etapas }, { count: clanActividades }, { data: indicadores }] =
    await Promise.all([
      supabase
        .from("etapas")
        .select("id, rama, orden, pruebas(count)")
        .order("rama")
        .order("orden"),
      supabase
        .from("clan_actividades")
        .select("id", { count: "exact", head: true }),
      supabase.from("indicadores_logro").select("rama"),
    ]);

  const indicadoresPorRama = new Map<string, number>();
  for (const indicador of indicadores ?? []) {
    const rama = indicador.rama as string;
    indicadoresPorRama.set(rama, (indicadoresPorRama.get(rama) ?? 0) + 1);
  }

  const summary = new Map<RamaCatalogo, CatalogSummary>();
  for (const etapa of (etapas ?? []) as (Pick<Etapa, "id" | "rama"> & {
    pruebas?: { count: number }[];
  })[]) {
    if (
      etapa.rama !== "manada" &&
      etapa.rama !== "tropa" &&
      etapa.rama !== "comunidad" &&
      etapa.rama !== "clan"
    ) {
      continue;
    }
    const current = summary.get(etapa.rama) ?? {
      rama: etapa.rama,
      etapas: 0,
      pruebas: 0,
      actividades: 0,
      indicadores: 0,
    };
    current.etapas += 1;
    current.pruebas += etapa.pruebas?.[0]?.count ?? 0;
    summary.set(etapa.rama, current);
  }

  const clan = summary.get("clan");
  if (clan) {
    clan.actividades = clanActividades ?? 0;
  }

  for (const item of summary.values()) {
    item.indicadores = indicadoresPorRama.get(item.rama) ?? 0;
  }

  return (["manada", "tropa", "comunidad", "clan"] as RamaCatalogo[])
    .map((rama) => summary.get(rama))
    .filter((item): item is CatalogSummary => Boolean(item));
}

async function listEtapasByRamaImpl(
  rama: RamaCatalogo,
): Promise<Etapa[]> {
  const supabase = createAdminClient();
  const { data, error } = await supabase
    .from("etapas")
    .select(
      "id, rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset, basicos_requeridos, opcionales_requeridos, personales_requeridos, indicadores_requeridos, created_at, updated_at, pruebas(count)",
    )
    .eq("rama", rama)
    .order("orden");

  if (error) throw new Error(error.message);
  return (data ?? []) as Etapa[];
}

export async function getEtapaById(id: string): Promise<Etapa | null> {
  const supabase = await createClient();
  const { data } = await supabase
    .from("etapas")
    .select(
      "id, rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset, basicos_requeridos, opcionales_requeridos, personales_requeridos, indicadores_requeridos, created_at, updated_at",
    )
    .eq("id", id)
    .maybeSingle();

  return (data as Etapa | null) ?? null;
}

async function listPruebasByEtapaImpl(etapaId: string): Promise<Prueba[]> {
  const supabase = createAdminClient();
  const { data, error } = await supabase
    .from("pruebas")
    .select(
      "id, etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo, created_at, updated_at",
    )
    .eq("etapa_id", etapaId)
    .order("grupo_orden")
    .order("orden");

  if (error) throw new Error(error.message);
  return (data ?? []) as Prueba[];
}

export async function getPruebaById(id: string): Promise<Prueba | null> {
  const supabase = await createClient();
  const { data } = await supabase
    .from("pruebas")
    .select(
      "id, etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo, created_at, updated_at",
    )
    .eq("id", id)
    .maybeSingle();

  return (data as Prueba | null) ?? null;
}

async function listClanActividadesImpl(
  q = "",
): Promise<ClanActividad[]> {
  const supabase = createAdminClient();
  let query = supabase
    .from("clan_actividades")
    .select(
      "id, area, area_orden, subarea, subarea_orden, nombre, descripcion, tipo, orden",
    )
    .order("area_orden")
    .order("subarea_orden")
    .order("orden");

  const search = q.replace(/[(),%]/g, " ").trim();
  if (search) {
    query = query.or(
      `nombre.ilike.%${search}%,area.ilike.%${search}%,subarea.ilike.%${search}%`,
    );
  }

  const { data, error } = await query;
  if (error) throw new Error(error.message);
  return (data ?? []) as ClanActividad[];
}

export async function countEtapasByRama(rama: RamaCatalogo) {
  const supabase = await createClient();
  const { count } = await supabase
    .from("etapas")
    .select("id", { count: "exact", head: true })
    .eq("rama", rama);
  return count ?? 0;
}

export function nextOrden(items: { orden: number }[]) {
  return items.reduce((max, item) => Math.max(max, item.orden), 0) + 1;
}

export function nextGrupoOrden(items: { grupo_orden: number }[]) {
  return items.reduce((max, item) => Math.max(max, item.grupo_orden), 0) + 1;
}

async function listIndicadoresByRamaImpl(
  rama: RamaCatalogo,
): Promise<IndicadorLogro[]> {
  const supabase = createAdminClient();
  const { data, error } = await supabase
    .from("indicadores_logro")
    .select(
      "id, rama, area, area_orden, orden, descripcion, created_at, updated_at",
    )
    .eq("rama", rama)
    .order("area_orden")
    .order("orden");

  if (error) throw new Error(error.message);
  return (data ?? []) as IndicadorLogro[];
}

export async function getIndicadorById(
  id: string,
): Promise<IndicadorLogro | null> {
  const supabase = await createClient();
  const { data } = await supabase
    .from("indicadores_logro")
    .select(
      "id, rama, area, area_orden, orden, descripcion, created_at, updated_at",
    )
    .eq("id", id)
    .maybeSingle();

  return (data as IndicadorLogro | null) ?? null;
}

export function nextAreaOrden(items: { area_orden: number }[]) {
  return items.reduce((max, item) => Math.max(max, item.area_orden), 0) + 1;
}

export const getCatalogSummary: () => Promise<CatalogSummary[]> =
  unstable_cache(getCatalogSummaryImpl, ["catalogo-summary"], {
    revalidate: 300,
    tags: ["catalogo"],
  });

export const listEtapasByRama: (rama: RamaCatalogo) => Promise<Etapa[]> =
  unstable_cache(listEtapasByRamaImpl, ["catalogo-etapas"], {
    revalidate: 300,
    tags: ["catalogo"],
  });

export const listPruebasByEtapa: (etapaId: string) => Promise<Prueba[]> =
  unstable_cache(listPruebasByEtapaImpl, ["catalogo-pruebas"], {
    revalidate: 300,
    tags: ["catalogo"],
  });

export const listClanActividades: (q?: string) => Promise<ClanActividad[]> =
  unstable_cache(listClanActividadesImpl, ["catalogo-actividades-clan"], {
    revalidate: 300,
    tags: ["catalogo"],
  });

export const listIndicadoresByRama: (
  rama: RamaCatalogo,
) => Promise<IndicadorLogro[]> = unstable_cache(
  listIndicadoresByRamaImpl,
  ["catalogo-indicadores-rama"],
  { revalidate: 300, tags: ["catalogo"] },
);

export function agruparIndicadoresPorArea(indicadores: IndicadorLogro[]) {
  const map = new Map<string, IndicadorLogro[]>();
  for (const indicador of indicadores) {
    const items = map.get(indicador.area) ?? [];
    items.push(indicador);
    map.set(indicador.area, items);
  }
  return Array.from(map.entries())
    .map(([area, items]) => ({
      area,
      orden: items[0]?.area_orden ?? 0,
      items: [...items].sort((a, b) => a.orden - b.orden),
    }))
    .sort((a, b) => a.orden - b.orden);
}
