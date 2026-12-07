import "server-only";

import { cache } from "react";
import { headers } from "next/headers";
import { redirect } from "next/navigation";
import type { SupabaseClient } from "@supabase/supabase-js";

import { USER_HEADER } from "@/lib/auth/constants";
import { createClient } from "@/lib/supabase/server";
import type { Profile } from "@/lib/types";

export type SessionUser = {
  id: string;
};

export type Session = {
  supabase: SupabaseClient;
  user: SessionUser | null;
  profile: Profile | null;
};

const PROFILE_SELECT =
  "id, nombres, apellidos, email, fecha_nacimiento, avatar_url, rol, rama, unidad_id, subgrupo_id, es_lider, activo, created_at, updated_at, unidad:unidades(id, nombre, tipo, es_staff), subgrupo:subgrupos(id, nombre, tipo, rama, unidad_id, es_sin_asignar)";

export const getSession = cache(async (): Promise<Session> => {
  const supabase = await createClient();
  const requestHeaders = await headers();

  // El proxy ya verificó el JWT con getClaims() y dejó el id en este header.
  // Si la ruta se ejecuta sin proxy, se verifica acá como respaldo.
  let userId = requestHeaders.get(USER_HEADER);

  if (!userId) {
    const { data } = await supabase.auth.getClaims();
    const sub = data?.claims?.sub;
    userId = typeof sub === "string" ? sub : null;
  }

  if (!userId) {
    return { supabase, user: null, profile: null };
  }

  const { data } = await supabase
    .from("profiles")
    .select(PROFILE_SELECT)
    .eq("id", userId)
    .maybeSingle();

  return {
    supabase,
    user: { id: userId },
    profile: (data as Profile | null) ?? null,
  };
});

export type StaffSession = {
  supabase: SupabaseClient;
  user: SessionUser;
  profile: Profile;
};

export async function requireStaff(): Promise<StaffSession> {
  const session = await getSession();

  if (!session.user) {
    redirect("/login");
  }

  if (!session.profile) {
    redirect("/sin-acceso?motivo=perfil");
  }

  const profile = session.profile;
  const esLider = profile.rol === "joven" && profile.es_lider;

  if (profile.rol !== "admin" && profile.rol !== "adulto" && !esLider) {
    redirect("/sin-acceso?motivo=rol");
  }

  if (profile.rol !== "admin" && profile.unidad?.es_staff) {
    redirect("/sin-acceso?motivo=staff");
  }

  if (!profile.activo) {
    redirect("/sin-acceso?motivo=inactivo");
  }

  return {
    supabase: session.supabase,
    user: session.user,
    profile,
  };
}

export async function requireAdmin(): Promise<StaffSession> {
  const session = await requireStaff();

  if (session.profile.rol !== "admin") {
    redirect("/sin-acceso?motivo=permiso");
  }

  return session;
}

export async function requireUnitManager(): Promise<StaffSession> {
  const session = await requireStaff();

  if (session.profile.rol !== "admin" && session.profile.rol !== "adulto") {
    redirect("/sin-acceso?motivo=permiso");
  }

  return session;
}
