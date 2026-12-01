import "server-only";

import { createClient } from "@/lib/supabase/server";
import type {
  ClanActividad,
  Etapa,
  Prueba,
  RamaCatalogo,
} from "@/lib/types";

export type CatalogSummary = {
  rama: RamaCatalogo;
  etapas: number;
  pruebas: number;
  actividades: number;
};

export async function getCatalogSummary(): Promise<CatalogSummary[]> {
  const supabase = await createClient();

  const [{ data: etapas }, { count: clanActividades }] = await Promise.all([
    supabase
      .from("etapas")
      .select("id, rama, orden, pruebas(count)")
      .order("rama")
      .order("orden"),
    supabase
      .from("clan_actividades")
      .select("id", { count: "exact", head: true }),
  ]);

  const summary = new Map<RamaCatalogo, CatalogSummary>();
  for (const etapa of (etapas ?? []) as (Pick<Etapa, "id" | "rama"> & {
    pruebas?: { count: number }[];
  })[]) {
    if (
      etapa.rama !== "manada" &&
      etapa.rama !== "tropa" &&
      etapa.rama !== "clan"
    ) {
      continue;
    }
    const current = summary.get(etapa.rama) ?? {
      rama: etapa.rama,
      etapas: 0,
      pruebas: 0,
      actividades: 0,
    };
    current.etapas += 1;
    current.pruebas += etapa.pruebas?.[0]?.count ?? 0;
    summary.set(etapa.rama, current);
  }

  const clan = summary.get("clan");
  if (clan) {
    clan.actividades = clanActividades ?? 0;
  }

  return (["manada", "tropa", "clan"] as RamaCatalogo[])
    .map((rama) => summary.get(rama))
    .filter((item): item is CatalogSummary => Boolean(item));
}

export async function listEtapasByRama(
  rama: RamaCatalogo,
): Promise<Etapa[]> {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from("etapas")
    .select(
      "id, rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset, basicos_requeridos, opcionales_requeridos, personales_requeridos, created_at, updated_at, pruebas(count)",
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
      "id, rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset, basicos_requeridos, opcionales_requeridos, personales_requeridos, created_at, updated_at",
    )
    .eq("id", id)
    .maybeSingle();

  return (data as Etapa | null) ?? null;
}

export async function listPruebasByEtapa(etapaId: string): Promise<Prueba[]> {
  const supabase = await createClient();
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

export async function listClanActividades(q = ""): Promise<ClanActividad[]> {
  const supabase = await createClient();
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
