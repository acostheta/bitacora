import "server-only";

import { createClient } from "@/lib/supabase/server";
import {
  RAMAS,
  ROLES,
  type Profile,
  type Rama,
  type Subgrupo,
} from "@/lib/types";
import {
  pageRange,
  totalPages,
} from "@/lib/utils";

export const USERS_PAGE_SIZE = 20;

const PROFILE_SELECT =
  "id, nombres, apellidos, email, fecha_nacimiento, avatar_url, rol, rama, subgrupo_id, activo, created_at, updated_at, subgrupo:subgrupos(id, nombre, tipo, rama)";

export type UserFilters = {
  q: string;
  rol: string;
  rama: string;
  subgrupo: string;
  activo: string;
  page: number;
};

export type UserListResult = {
  rows: Profile[];
  total: number;
  page: number;
  pageSize: number;
  totalPages: number;
};

const UUID_REGEX =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function parseUserFilters(params: {
  q?: string;
  rol?: string;
  rama?: string;
  subgrupo?: string;
  activo?: string;
  page?: string;
}): UserFilters {
  const rol = ROLES.includes(params.rol as never) ? params.rol! : "todos";
  const rama = RAMAS.includes(params.rama as never) ? params.rama! : "todas";
  const subgrupo = UUID_REGEX.test(params.subgrupo ?? "")
    ? params.subgrupo!
    : "";
  const activo = ["activos", "inactivos"].includes(params.activo ?? "")
    ? params.activo!
    : "todos";
  const page = Math.max(1, Number(params.page ?? 1) || 1);

  return {
    q: (params.q ?? "").trim().slice(0, 80),
    rol,
    rama,
    subgrupo,
    activo,
    page,
  };
}

export function cleanSearch(value: string) {
  return value.replace(/[(),%]/g, " ").trim();
}

export async function listProfiles(
  viewer: Pick<Profile, "rol" | "rama">,
  filters: UserFilters,
): Promise<UserListResult> {
  const supabase = await createClient();
  const { from, to } = pageRange(filters.page, USERS_PAGE_SIZE);

  let query = supabase
    .from("profiles")
    .select(PROFILE_SELECT, { count: "exact" });

  if (viewer.rol === "adulto") {
    query = query.eq("rol", "joven").eq("rama", viewer.rama ?? "tropa");
  } else {
    if (filters.rol !== "todos") query = query.eq("rol", filters.rol);
    if (filters.rama !== "todas") query = query.eq("rama", filters.rama);
  }

  if (filters.subgrupo) query = query.eq("subgrupo_id", filters.subgrupo);
  if (filters.activo === "activos") query = query.eq("activo", true);
  if (filters.activo === "inactivos") query = query.eq("activo", false);

  const search = cleanSearch(filters.q);
  if (search) {
    query = query.or(
      `nombres.ilike.%${search}%,apellidos.ilike.%${search}%,email.ilike.%${search}%`,
    );
  }

  const { data, count, error } = await query
    .order("created_at", { ascending: false })
    .range(from, to);

  if (error) {
    throw new Error(error.message);
  }

  const total = count ?? 0;

  return {
    rows: (data ?? []) as unknown as Profile[],
    total,
    page: filters.page,
    pageSize: USERS_PAGE_SIZE,
    totalPages: totalPages(total, USERS_PAGE_SIZE),
  };
}

export async function getProfileById(id: string): Promise<Profile | null> {
  const supabase = await createClient();
  const { data } = await supabase
    .from("profiles")
    .select(PROFILE_SELECT)
    .eq("id", id)
    .maybeSingle();

  return (data as unknown as Profile | null) ?? null;
}

export async function listSubgrupoOptions(
  viewer: Pick<Profile, "rol" | "rama">,
): Promise<Pick<Subgrupo, "id" | "nombre" | "tipo" | "rama">[]> {
  const supabase = await createClient();
  let query = supabase
    .from("subgrupos")
    .select("id, nombre, tipo, rama")
    .order("rama")
    .order("nombre");

  if (viewer.rol === "adulto" && viewer.rama) {
    query = query.eq("rama", viewer.rama);
  }

  const { data, error } = await query;
  if (error) throw new Error(error.message);

  return (data ?? []) as Pick<Subgrupo, "id" | "nombre" | "tipo" | "rama">[];
}

export function subgruposForRama(
  subgrupos: Pick<Subgrupo, "id" | "nombre" | "tipo" | "rama">[],
  rama: Rama | "",
) {
  if (!rama) return [];
  return subgrupos.filter((subgrupo) => subgrupo.rama === rama);
}
