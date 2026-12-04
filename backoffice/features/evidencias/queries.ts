import "server-only";

import { createClient } from "@/lib/supabase/server";
import type { Evidencia, Profile } from "@/lib/types";
import { pageRange, totalPages } from "@/lib/utils";

const UUID_REGEX =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export const EVIDENCIAS_PAGE_SIZE = 24;

const EVIDENCIA_SELECT = `
  id, joven_id, prueba_id, clan_etapa_id, clan_actividad_id, clan_personal_id,
  media_path, media_tipo, descripcion, created_at, updated_at,
  joven:profiles!evidencias_joven_id_fkey(
    id, nombres, apellidos, rama, unidad_id, subgrupo_id, es_lider,
    unidad:unidades(nombre, es_staff),
    equipo:subgrupos(nombre)
  ),
  prueba:pruebas!evidencias_prueba_id_fkey(
    nombre,
    etapa:etapas!pruebas_etapa_id_fkey(nombre, rama)
  ),
  clan_etapa:etapas!evidencias_clan_etapa_id_fkey(nombre, rama),
  clan_actividad:clan_actividades!evidencias_clan_actividad_id_fkey(nombre, area, subarea),
  clan_personal:clan_actividades_personales!evidencias_clan_personal_id_fkey(nombre)
`;

export type EvidenciaFilters = {
  joven: string;
  tipo: string;
  unidad: string;
  equipo: string;
  page: number;
};

export type EvidenciaListResult = {
  rows: Evidencia[];
  total: number;
  page: number;
  pageSize: number;
  totalPages: number;
  urls: Map<string, string>;
};

export function parseEvidenciaFilters(params: {
  joven?: string;
  tipo?: string;
  unidad?: string;
  equipo?: string;
  page?: string;
}): EvidenciaFilters {
  return {
    joven: UUID_REGEX.test(params.joven ?? "") ? params.joven! : "",
    tipo: params.tipo === "foto" || params.tipo === "video" ? params.tipo : "todos",
    unidad: UUID_REGEX.test(params.unidad ?? "") ? params.unidad! : "",
    equipo: UUID_REGEX.test(params.equipo ?? "") ? params.equipo! : "",
    page: Math.max(1, Number(params.page ?? 1) || 1),
  };
}

function vacio(): EvidenciaListResult {
  return {
    rows: [],
    total: 0,
    page: 1,
    pageSize: EVIDENCIAS_PAGE_SIZE,
    totalPages: 1,
    urls: new Map(),
  };
}

export async function listEvidencias(
  filters: EvidenciaFilters,
  viewer: Pick<
    Profile,
    "rol" | "unidad_id" | "subgrupo_id" | "es_lider"
  >,
): Promise<EvidenciaListResult> {
  const supabase = await createClient();
  const { from, to } = pageRange(filters.page, EVIDENCIAS_PAGE_SIZE);

  let unidad = "";
  let equipo = "";

  if (viewer.rol === "admin") {
    unidad = filters.unidad;
    equipo = filters.equipo;
  } else if (viewer.rol === "adulto") {
    unidad = viewer.unidad_id;
    equipo = filters.equipo;
  } else if (viewer.rol === "joven" && viewer.es_lider) {
    equipo = viewer.subgrupo_id ?? "";
  } else {
    return vacio();
  }

  let query = supabase
    .from("evidencias")
    .select(EVIDENCIA_SELECT, { count: "exact" });

  if (filters.joven) {
    query = query.eq("joven_id", filters.joven);
  }

  if (filters.tipo !== "todos") {
    query = query.eq("media_tipo", filters.tipo);
  }

  if (unidad || equipo) {
    let jovenesQuery = supabase
      .from("profiles")
      .select("id")
      .eq("rol", "joven");

    if (unidad) jovenesQuery = jovenesQuery.eq("unidad_id", unidad);
    if (equipo) jovenesQuery = jovenesQuery.eq("subgrupo_id", equipo);

    const { data: jovenes, error: jovenesError } = await jovenesQuery;
    if (jovenesError) throw new Error(jovenesError.message);

    const ids = (jovenes ?? []).map((joven) => joven.id as string);
    if (ids.length === 0) return vacio();

    query = query.in("joven_id", ids);
  }

  const { data, count, error } = await query
    .order("created_at", { ascending: false })
    .range(from, to);

  if (error) throw new Error(error.message);

  const rows = (data ?? []) as unknown as Evidencia[];
  const urls = await signedUrls(rows.map((row) => row.media_path));

  return {
    rows,
    total: count ?? 0,
    page: filters.page,
    pageSize: EVIDENCIAS_PAGE_SIZE,
    totalPages: totalPages(count ?? 0, EVIDENCIAS_PAGE_SIZE),
    urls,
  };
}

export async function getEvidenciaById(id: string): Promise<Evidencia | null> {
  const supabase = await createClient();
  const { data } = await supabase
    .from("evidencias")
    .select(EVIDENCIA_SELECT)
    .eq("id", id)
    .maybeSingle();

  return (data as unknown as Evidencia | null) ?? null;
}

export async function signedUrls(paths: string[]) {
  const unique = Array.from(new Set(paths.filter(Boolean)));
  const result = new Map<string, string>();

  if (unique.length === 0) return result;

  const supabase = await createClient();
  const { data } = await supabase.storage
    .from("evidencias-media")
    .createSignedUrls(unique, 120);

  for (const item of data ?? []) {
    if (item.signedUrl) {
      result.set(item.path ?? "", item.signedUrl);
    }
  }

  return result;
}

export async function signedUrl(path: string) {
  const supabase = await createClient();
  const { data } = await supabase.storage
    .from("evidencias-media")
    .createSignedUrl(path, 300);

  return data?.signedUrl ?? null;
}

export type JovenEnAlcance = Pick<
  Profile,
  "id" | "nombres" | "apellidos" | "rama" | "unidad_id" | "subgrupo_id"
> & {
  unidad?: { nombre: string; es_staff: boolean } | null;
  equipo?: { nombre: string } | null;
};

export async function listJovenesAlcance(
  viewer: Pick<
    Profile,
    "rol" | "unidad_id" | "subgrupo_id" | "es_lider"
  >,
): Promise<JovenEnAlcance[]> {
  if (
    viewer.rol !== "admin" &&
    viewer.rol !== "adulto" &&
    !(viewer.rol === "joven" && viewer.es_lider)
  ) {
    return [];
  }

  const supabase = await createClient();
  let query = supabase
    .from("profiles")
    .select(
      "id, nombres, apellidos, rama, unidad_id, subgrupo_id, unidad:unidades(nombre, es_staff), equipo:subgrupos(nombre)",
    )
    .eq("rol", "joven")
    .order("nombres");

  if (viewer.rol === "adulto") {
    query = query.eq("unidad_id", viewer.unidad_id);
  }

  if (viewer.rol === "joven") {
    query = query.eq("subgrupo_id", viewer.subgrupo_id ?? "");
  }

  const { data, error } = await query;
  if (error) throw new Error(error.message);

  return (data ?? []) as unknown as JovenEnAlcance[];
}

export function evidenciaTitulo(evidencia: Evidencia) {
  if (evidencia.prueba) {
    const etapa = evidencia.prueba.etapa?.nombre;
    return etapa
      ? `${etapa} · ${evidencia.prueba.nombre}`
      : evidencia.prueba.nombre;
  }

  if (evidencia.clan_actividad) {
    return `${evidencia.clan_actividad.area} · ${evidencia.clan_actividad.nombre}`;
  }

  if (evidencia.clan_personal) {
    return `Actividad personal · ${evidencia.clan_personal.nombre}`;
  }

  return "Evidencia";
}
