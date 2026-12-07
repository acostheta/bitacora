import "server-only";

import { unstable_cache } from "next/cache";

import { createAdminClient } from "@/lib/supabase/admin";
import { createClient } from "@/lib/supabase/server";
import {
  TIPOS_UNIDAD,
  capacidadUnidad,
  porcentajeMembresia,
  tipoUnidad,
  type Profile,
  type Rama,
  type Subgrupo,
  type TipoUnidad,
  type Unidad,
} from "@/lib/types";

export type UnidadConResumen = Unidad & {
  equipos: number;
  adultos: number;
  jovenes: number;
  capacidad: number | null;
  porcentaje: number | null;
};

export type UnidadFilters = {
  q: string;
  tipo: TipoUnidad | "todos";
  sort: "nombre" | "tipo" | "adultos" | "jovenes" | "porcentaje";
  dir: "asc" | "desc";
};

export type EquipoConResumen = Subgrupo & {
  profiles?: { count: number }[];
};

export function parseUnidadFilters(params: {
  q?: string;
  tipo?: string;
  sort?: string;
  dir?: string;
}): UnidadFilters {
  const tipo = TIPOS_UNIDAD.includes(params.tipo as TipoUnidad)
    ? (params.tipo as TipoUnidad)
    : "todos";
  const sort = [
    "nombre",
    "tipo",
    "adultos",
    "jovenes",
    "porcentaje",
  ].includes(params.sort ?? "")
    ? (params.sort as UnidadFilters["sort"])
    : "nombre";
  const dir = params.dir === "desc" ? "desc" : "asc";

  return {
    q: (params.q ?? "").trim().slice(0, 80),
    tipo,
    sort,
    dir,
  };
}

async function listUnidadesBaseImpl(): Promise<UnidadConResumen[]> {
  const supabase = createAdminClient();

  const [unitsResult, profilesResult] = await Promise.all([
    supabase
      .from("unidades")
      .select(
        "id, nombre, tipo, es_staff, created_at, updated_at, subgrupos(count)",
      )
      .order("es_staff")
      .order("nombre"),
    supabase.from("profiles").select("unidad_id, rol"),
  ]);

  if (unitsResult.error) throw new Error(unitsResult.error.message);
  if (profilesResult.error) throw new Error(profilesResult.error.message);

  const conteos = new Map<string, { adultos: number; jovenes: number }>();
  for (const profile of profilesResult.data ?? []) {
    const unidadId = profile.unidad_id as string;
    const current = conteos.get(unidadId) ?? { adultos: 0, jovenes: 0 };
    if (profile.rol === "adulto") current.adultos += 1;
    if (profile.rol === "joven") current.jovenes += 1;
    conteos.set(unidadId, current);
  }

  return (
    (unitsResult.data ?? []) as unknown as (Unidad & {
      subgrupos?: { count: number }[];
    })[]
  ).map((unidad) => {
    const tipo = tipoUnidad(unidad);
    const counts = conteos.get(unidad.id) ?? { adultos: 0, jovenes: 0 };

    return {
      ...unidad,
      equipos: unidad.subgrupos?.[0]?.count ?? 0,
      adultos: counts.adultos,
      jovenes: counts.jovenes,
      capacidad: capacidadUnidad(tipo),
      porcentaje: porcentajeMembresia(counts.jovenes, tipo),
    };
  });
}

const listUnidadesBase = unstable_cache(
  listUnidadesBaseImpl,
  ["unidades-lista"],
  { revalidate: 300, tags: ["unidades"] },
);

export async function listUnidades(
  viewer: Pick<Profile, "rol" | "unidad_id">,
  filters: UnidadFilters = parseUnidadFilters({}),
): Promise<UnidadConResumen[]> {
  const todas = await listUnidadesBase();

  const rows =
    viewer.rol === "admin"
      ? todas
      : todas.filter(
          (unidad) => unidad.id === viewer.unidad_id && !unidad.es_staff,
        );

  const search = filters.q.toLowerCase();

  const filtered = rows.filter((unidad) => {
    if (filters.tipo !== "todos" && tipoUnidad(unidad) !== filters.tipo) {
      return false;
    }
    if (!search) return true;
    return (
      unidad.nombre.toLowerCase().includes(search) ||
      unidad.id.toLowerCase().includes(search)
    );
  });

  filtered.sort((a, b) => {
    let result = 0;

    switch (filters.sort) {
      case "tipo":
        result = tipoUnidad(a).localeCompare(tipoUnidad(b));
        break;
      case "adultos":
        result = a.adultos - b.adultos;
        break;
      case "jovenes":
        result = a.jovenes - b.jovenes;
        break;
      case "porcentaje":
        result = (a.porcentaje ?? -1) - (b.porcentaje ?? -1);
        break;
      default:
        result = a.nombre.localeCompare(b.nombre);
    }

    return filters.dir === "desc" ? -result : result;
  });

  return filtered;
}

async function getUnidadImpl(id: string): Promise<Unidad | null> {
  const supabase = createAdminClient();
  const { data, error } = await supabase
    .from("unidades")
    .select(
      "id, nombre, tipo, es_staff, lugar_reunion, hora_reunion, dia_reunion, created_at, updated_at",
    )
    .eq("id", id)
    .maybeSingle();

  if (error) throw new Error(error.message);
  return (data as Unidad | null) ?? null;
}

const getUnidadCached = unstable_cache(getUnidadImpl, ["unidad"], {
  revalidate: 300,
  tags: ["unidades"],
});

export async function getUnidad(
  id: string,
  viewer: Pick<Profile, "rol" | "unidad_id">,
): Promise<Unidad | null> {
  const unidad = await getUnidadCached(id);
  if (!unidad) return null;

  if (
    viewer.rol !== "admin" &&
    (unidad.es_staff || unidad.id !== viewer.unidad_id)
  ) {
    return null;
  }

  return unidad;
}

async function getEquipoImpl(id: string): Promise<EquipoConResumen | null> {
  const supabase = createAdminClient();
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

export const getEquipo = unstable_cache(getEquipoImpl, ["equipo"], {
  revalidate: 300,
  tags: ["unidades"],
});

async function listEquiposImpl(
  unidadId: string,
): Promise<EquipoConResumen[]> {
  const supabase = createAdminClient();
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

export const listEquipos = unstable_cache(listEquiposImpl, ["equipos"], {
  revalidate: 300,
  tags: ["unidades"],
});

type EquipoOption = Pick<
  Subgrupo,
  "id" | "nombre" | "unidad_id" | "es_sin_asignar"
>;

async function listEquiposOptionsImpl(
  unidadId: string,
): Promise<EquipoOption[]> {
  const supabase = createAdminClient();
  const { data, error } = await supabase
    .from("subgrupos")
    .select("id, nombre, unidad_id, es_sin_asignar")
    .eq("unidad_id", unidadId)
    .order("es_sin_asignar", { ascending: false })
    .order("nombre");

  if (error) throw new Error(error.message);
  return (data ?? []) as EquipoOption[];
}

export const listEquiposOptions: (
  unidadId: string,
) => Promise<EquipoOption[]> = unstable_cache(
  listEquiposOptionsImpl,
  ["equipos-options"],
  { revalidate: 300, tags: ["unidades"] },
);

export async function listMiembros(unidadId: string): Promise<Profile[]> {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from("profiles")
    .select(
      "id, nombres, apellidos, email, fecha_nacimiento, rol, rama, unidad_id, subgrupo_id, es_lider, activo, created_at, updated_at, subgrupo:subgrupos(id, nombre, tipo, rama, unidad_id, es_sin_asignar)",
    )
    .eq("unidad_id", unidadId)
    .order("rol")
    .order("nombres");

  if (error) throw new Error(error.message);
  return (data ?? []) as unknown as Profile[];
}

export function resumenMiembros(miembros: Profile[]) {
  const adultos = miembros.filter(
    (miembro) => miembro.rol === "adulto",
  ).length;
  const jovenes = miembros.filter(
    (miembro) => miembro.rol === "joven",
  ).length;

  return { adultos, jovenes };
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
  return unidad.equipos;
}

export function contarMiembrosEquipo(equipo: EquipoConResumen) {
  return equipo.profiles?.[0]?.count ?? 0;
}
