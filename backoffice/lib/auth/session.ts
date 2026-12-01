import "server-only";

import { cache } from "react";
import { redirect } from "next/navigation";
import type { SupabaseClient, User } from "@supabase/supabase-js";

import { createClient } from "@/lib/supabase/server";
import type { Profile } from "@/lib/types";

export type Session = {
  supabase: SupabaseClient;
  user: User | null;
  profile: Profile | null;
};

const PROFILE_SELECT =
  "id, nombres, apellidos, email, fecha_nacimiento, avatar_url, rol, rama, subgrupo_id, activo, created_at, updated_at, subgrupo:subgrupos(id, nombre, tipo, rama)";

export const getSession = cache(async (): Promise<Session> => {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) {
    return { supabase, user: null, profile: null };
  }

  const { data } = await supabase
    .from("profiles")
    .select(PROFILE_SELECT)
    .eq("id", user.id)
    .maybeSingle();

  return { supabase, user, profile: (data as Profile | null) ?? null };
});

export type StaffSession = {
  supabase: SupabaseClient;
  user: User;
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

  if (session.profile.rol !== "admin" && session.profile.rol !== "adulto") {
    redirect("/sin-acceso?motivo=rol");
  }

  if (!session.profile.activo) {
    redirect("/sin-acceso?motivo=inactivo");
  }

  return {
    supabase: session.supabase,
    user: session.user,
    profile: session.profile,
  };
}

export async function requireAdmin(): Promise<StaffSession> {
  const session = await requireStaff();

  if (session.profile.rol !== "admin") {
    redirect("/sin-acceso?motivo=permiso");
  }

  return session;
}
