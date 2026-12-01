import "server-only";

import { createClient } from "@/lib/supabase/server";
import { RAMAS, type Evidencia, type Profile, type Rama } from "@/lib/types";
import { pageRange, totalPages } from "@/lib/utils";

export const EVIDENCIAS_PAGE_SIZE = 24;

const EVIDENCIA_SELECT = `
  id, joven_id, prueba_id, clan_etapa_id, clan_actividad_id, clan_personal_id,
  media_path, media_tipo, descripcion, created_at, updated_at,
  joven:profiles!evidencias_joven_id_fkey(nombres, apellidos, rama),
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
  rama: Rama | "todas";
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
  rama?: string;
  page?: string;
}): EvidenciaFilters {
  return {
    joven: params.joven ?? "",
    tipo: params.tipo === "foto" || params.tipo === "video" ? params.tipo : "todos",
    rama: RAMAS.includes(params.rama as Rama)
      ? (params.rama as Rama)
      : "todas",
    page: Math.max(1, Number(params.page ?? 1) || 1),
  };
}

export async function listEvidencias(
  filters: EvidenciaFilters,
  viewer: Pick<Profile, "rol" | "rama">,
): Promise<EvidenciaListResult> {
  const supabase = await createClient();
  const { from, to } = pageRange(filters.page, EVIDENCIAS_PAGE_SIZE);

  let query = supabase
    .from("evidencias")
    .select(EVIDENCIA_SELECT, { count: "exact" });

  if (filters.joven) {
    query = query.eq("joven_id", filters.joven);
  }

  if (filters.tipo !== "todos") {
    query = query.eq("media_tipo", filters.tipo);
  }

  if (viewer.rol === "admin" && filters.rama !== "todas") {
    const { data: jovenes, error: jovenesError } = await supabase
      .from("profiles")
      .select("id")
      .eq("rol", "joven")
      .eq("rama", filters.rama);

    if (jovenesError) throw new Error(jovenesError.message);

    const ids = (jovenes ?? []).map((joven) => joven.id as string);

    if (ids.length === 0) {
      return {
        rows: [],
        total: 0,
        page: 1,
        pageSize: EVIDENCIAS_PAGE_SIZE,
        totalPages: 1,
        urls: new Map(),
      };
    }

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

export async function listJovenes(
  rama: Rama | null,
): Promise<Pick<Profile, "id" | "nombres" | "apellidos" | "rama">[]> {
  const supabase = await createClient();
  let query = supabase
    .from("profiles")
    .select("id, nombres, apellidos, rama")
    .eq("rol", "joven")
    .order("rama")
    .order("nombres");

  if (rama) {
    query = query.eq("rama", rama);
  }

  const { data, error } = await query;

  if (error) throw new Error(error.message);

  return (data ?? []) as Pick<
    Profile,
    "id" | "nombres" | "apellidos" | "rama"
  >[];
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
