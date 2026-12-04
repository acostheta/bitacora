import "server-only";

import { createClient } from "@/lib/supabase/server";
import type { Profile, Rama, Subgrupo, Unidad } from "@/lib/types";

export type UnidadConResumen = Unidad & {
  subgrupos?: { count: number }[];
  profiles?: { count: number }[];
};

export type EquipoConResumen = Subgrupo & {
  profiles?: { count: number }[];
};

export async function listUnidades(
  viewer: Pick<Profile, "rol" | "unidad_id">,
): Promise<UnidadConResumen[]> {
  const supabase = await createClient();
  let query = supabase
    .from("unidades")
    .select(
      "id, nombre, tipo, es_staff, created_at, updated_at, subgrupos(count), profiles(count)",
    )
    .order("es_staff")
    .order("tipo")
    .order("nombre");

  if (viewer.rol !== "admin") {
    query = query.eq("id", viewer.unidad_id).eq("es_staff", false);
  }

  const { data, error } = await query;
  if (error) throw new Error(error.message);

  return (data ?? []) as unknown as UnidadConResumen[];
}

export async function getUnidad(
  id: string,
  viewer: Pick<Profile, "rol" | "unidad_id">,
): Promise<Unidad | null> {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from("unidades")
    .select("id, nombre, tipo, es_staff, created_at, updated_at")
    .eq("id", id)
    .maybeSingle();

  if (error) throw new Error(error.message);

  const unidad = (data as Unidad | null) ?? null;
  if (!unidad) return null;

  if (viewer.rol !== "admin" && (unidad.es_staff || unidad.id !== viewer.unidad_id)) {
    return null;
  }

  return unidad;
}

export async function getEquipo(
  id: string,
): Promise<EquipoConResumen | null> {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from("subgrupos")
    .select(
      "id, nombre, tipo, rama, unidad_id, es_sin_asignar, created_at, updated_at, profiles(count)",
    )
    .eq("id", id)
    .maybeSingle();

  if (error) throw new Error(error.message);
  return (data as unknown as EquipoConResumen | null) ?? null;
}

export async function listEquipos(
  unidadId: string,
): Promise<EquipoConResumen[]> {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from("subgrupos")
    .select(
      "id, nombre, tipo, rama, unidad_id, es_sin_asignar, created_at, updated_at, profiles(count)",
    )
    .eq("unidad_id", unidadId)
    .order("es_sin_asignar", { ascending: false })
    .order("nombre");

  if (error) throw new Error(error.message);
  return (data ?? []) as unknown as EquipoConResumen[];
}

export async function listMiembros(unidadId: string): Promise<Profile[]> {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from("profiles")
    .select(
      "id, nombres, apellidos, email, rol, rama, unidad_id, subgrupo_id, es_lider, activo, created_at, updated_at, subgrupo:subgrupos(id, nombre, tipo, rama, unidad_id, es_sin_asignar)",
    )
    .eq("unidad_id", unidadId)
    .order("rol")
    .order("nombres");

  if (error) throw new Error(error.message);
  return (data ?? []) as unknown as Profile[];
}

export async function listEquiposOptions(unidadId: string) {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from("subgrupos")
    .select("id, nombre, unidad_id, es_sin_asignar")
    .eq("unidad_id", unidadId)
    .order("es_sin_asignar", { ascending: false })
    .order("nombre");

  if (error) throw new Error(error.message);
  return (data ?? []) as Pick<
    Subgrupo,
    "id" | "nombre" | "unidad_id" | "es_sin_asignar"
  >[];
}

export function puedeGestionarUnidad(
  profile: Pick<Profile, "rol" | "unidad_id">,
  unidadId: string,
) {
  return profile.rol === "admin" || profile.unidad_id === unidadId;
}

export function puedeCrearUnidad(profile: Pick<Profile, "rol">) {
  return profile.rol === "admin";
}

export function tipoEquipoParaRama(rama: Rama | null) {
  return rama === "tropa" ? "patrulla" : "equipo";
}

export function contarEquipos(unidad: UnidadConResumen) {
  return unidad.subgrupos?.[0]?.count ?? 0;
}

export function contarMiembros(unidad: UnidadConResumen) {
  return unidad.profiles?.[0]?.count ?? 0;
}

export function contarMiembrosEquipo(equipo: EquipoConResumen) {
  return equipo.profiles?.[0]?.count ?? 0;
}
