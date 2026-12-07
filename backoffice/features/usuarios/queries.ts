import "server-only";

import { unstable_cache } from "next/cache";

import { createAdminClient } from "@/lib/supabase/admin";
import { createClient } from "@/lib/supabase/server";
import {
  ROLES,
  type Profile,
  type Subgrupo,
  type Unidad,
} from "@/lib/types";
import { pageRange, totalPages } from "@/lib/utils";

export const USERS_PAGE_SIZE = 20;

const PROFILE_SELECT =
  "id, nombres, apellidos, email, fecha_nacimiento, avatar_url, rol, rama, unidad_id, subgrupo_id, es_lider, activo, created_at, updated_at, unidad:unidades(id, nombre, tipo, es_staff), subgrupo:subgrupos(id, nombre, tipo, rama, unidad_id, es_sin_asignar)";

export type UserFilters = {
  q: string;
  rol: string;
  unidad: string;
  equipo: string;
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
  unidad?: string;
  equipo?: string;
  activo?: string;
  page?: string;
}): UserFilters {
  const rol = ROLES.includes(params.rol as never) ? params.rol! : "todos";
  const unidad = UUID_REGEX.test(params.unidad ?? "") ? params.unidad! : "";
  const equipo = UUID_REGEX.test(params.equipo ?? "") ? params.equipo! : "";
  const activo = ["activos", "inactivos"].includes(params.activo ?? "")
    ? params.activo!
    : "todos";
  const page = Math.max(1, Number(params.page ?? 1) || 1);

  return {
    q: (params.q ?? "").trim().slice(0, 80),
    rol,
    unidad,
    equipo,
    activo,
    page,
  };
}

export function cleanSearch(value: string) {
  return value.replace(/[(),%]/g, " ").trim();
}

export async function listProfiles(
  viewer: Pick<
    Profile,
    "rol" | "unidad_id" | "subgrupo_id" | "es_lider"
  >,
  filters: UserFilters,
): Promise<UserListResult> {
  const supabase = await createClient();
  const { from, to } = pageRange(filters.page, USERS_PAGE_SIZE);

  let query = supabase
    .from("profiles")
    .select(PROFILE_SELECT, { count: "exact" });

  if (viewer.rol === "admin") {
    if (filters.rol !== "todos") query = query.eq("rol", filters.rol);
    if (filters.unidad) query = query.eq("unidad_id", filters.unidad);
    if (filters.equipo) query = query.eq("subgrupo_id", filters.equipo);
  } else if (viewer.rol === "adulto") {
    query = query.eq("rol", "joven").eq("unidad_id", viewer.unidad_id);
    if (filters.equipo) query = query.eq("subgrupo_id", filters.equipo);
  } else if (viewer.rol === "joven" && viewer.es_lider) {
    query = query
      .eq("rol", "joven")
      .eq("subgrupo_id", viewer.subgrupo_id ?? "");
  } else {
    return {
      rows: [],
      total: 0,
      page: 1,
      pageSize: USERS_PAGE_SIZE,
      totalPages: 1,
    };
  }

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

type UnidadOption = Pick<Unidad, "id" | "nombre" | "tipo" | "es_staff">;
type EquipoOption = Pick<
  Subgrupo,
  "id" | "nombre" | "unidad_id" | "es_sin_asignar"
>;

const listUnidadesOptionsBase = unstable_cache(
  async (): Promise<UnidadOption[]> => {
    const supabase = createAdminClient();
    const { data, error } = await supabase
      .from("unidades")
      .select("id, nombre, tipo, es_staff")
      .order("es_staff")
      .order("tipo")
      .order("nombre");

    if (error) throw new Error(error.message);
    return (data ?? []) as UnidadOption[];
  },
  ["unidades-options"],
  { revalidate: 300, tags: ["unidades"] },
);

export async function listUnidadesOptions(
  viewer: Pick<Profile, "rol" | "unidad_id">,
): Promise<UnidadOption[]> {
  const todas = await listUnidadesOptionsBase();

  if (viewer.rol === "admin") return todas;

  return todas.filter(
    (unidad) => unidad.id === viewer.unidad_id && !unidad.es_staff,
  );
}

const listEquiposOptionsBase = unstable_cache(
  async (): Promise<EquipoOption[]> => {
    const supabase = createAdminClient();
    const { data, error } = await supabase
      .from("subgrupos")
      .select("id, nombre, unidad_id, es_sin_asignar")
      .order("es_sin_asignar", { ascending: false })
      .order("nombre");

    if (error) throw new Error(error.message);
    return (data ?? []) as EquipoOption[];
  },
  ["equipos-options-usuarios"],
  { revalidate: 300, tags: ["unidades"] },
);

export async function listEquiposOptions(
  viewer: Pick<Profile, "rol" | "unidad_id" | "subgrupo_id">,
): Promise<EquipoOption[]> {
  const todos = await listEquiposOptionsBase();

  if (viewer.rol === "admin") return todos;

  if (viewer.rol === "joven") {
    return todos.filter((equipo) => equipo.id === viewer.subgrupo_id);
  }

  return todos.filter((equipo) => equipo.unidad_id === viewer.unidad_id);
}

export function equiposDeUnidad(
  equipos: Pick<Subgrupo, "id" | "nombre" | "unidad_id" | "es_sin_asignar">[],
  unidadId: string,
) {
  return equipos.filter((equipo) => equipo.unidad_id === unidadId);
}
