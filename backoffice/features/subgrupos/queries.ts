import "server-only";

import { createClient } from "@/lib/supabase/server";
import type { Profile, Rama, Subgrupo } from "@/lib/types";

export type SubgrupoWithCount = Subgrupo & {
  profiles?: { count: number }[];
};

export async function listSubgrupos(
  viewer: Pick<Profile, "rol" | "rama">,
): Promise<SubgrupoWithCount[]> {
  const supabase = await createClient();
  let query = supabase
    .from("subgrupos")
    .select("id, nombre, tipo, rama, created_at, updated_at, profiles(count)")
    .order("rama")
    .order("nombre");

  if (viewer.rol === "adulto" && viewer.rama) {
    query = query.eq("rama", viewer.rama);
  }

  const { data, error } = await query;
  if (error) throw new Error(error.message);

  return (data ?? []) as SubgrupoWithCount[];
}

export async function getSubgrupoById(
  id: string,
): Promise<SubgrupoWithCount | null> {
  const supabase = await createClient();
  const { data } = await supabase
    .from("subgrupos")
    .select("id, nombre, tipo, rama, created_at, updated_at, profiles(count)")
    .eq("id", id)
    .maybeSingle();

  return (data as SubgrupoWithCount | null) ?? null;
}

export function canManageSubgrupos(profile: Pick<Profile, "rol" | "rama">) {
  if (profile.rol === "admin") return true;
  return profile.rama === "tropa" || profile.rama === "comunidad";
}

export function allowedSubgrupoRama(
  profile: Pick<Profile, "rol" | "rama">,
): "tropa" | "comunidad" | null {
  if (profile.rol === "admin") return null;
  if (profile.rama === "tropa" || profile.rama === "comunidad") {
    return profile.rama as "tropa" | "comunidad";
  }
  return null;
}

export function subgrupoCount(subgrupo: SubgrupoWithCount) {
  return subgrupo.profiles?.[0]?.count ?? 0;
}

export type { Rama };
