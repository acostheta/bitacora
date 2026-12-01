"use server";

import { redirect } from "next/navigation";

import { homeForRole, safeRedirect } from "@/lib/auth/redirects";
import { createClient } from "@/lib/supabase/server";

export type LoginState = { error: string | null };

export async function loginAction(
  _prevState: LoginState,
  formData: FormData,
): Promise<LoginState> {
  const email = String(formData.get("email") ?? "")
    .trim()
    .toLowerCase();
  const password = String(formData.get("password") ?? "");
  const redirectTo = safeRedirect(String(formData.get("redirectTo") ?? ""));

  if (!email || !password) {
    return { error: "Ingresá tu email y contraseña." };
  }

  const supabase = await createClient();
  const { error } = await supabase.auth.signInWithPassword({
    email,
    password,
  });

  if (error) {
    return { error: "Email o contraseña incorrectos." };
  }

  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) {
    return { error: "No se pudo iniciar la sesión. Intentá de nuevo." };
  }

  const { data: profile } = await supabase
    .from("profiles")
    .select("rol, activo")
    .eq("id", user.id)
    .maybeSingle<{ rol: string; activo: boolean }>();

  if (!profile) {
    await supabase.auth.signOut();
    return {
      error: "Tu usuario no tiene perfil en Bitácora. Contactá al administrador.",
    };
  }

  if (!profile.activo) {
    await supabase.auth.signOut();
    return {
      error: "Tu cuenta está inactiva. Contactá al administrador para activarla.",
    };
  }

  if (profile.rol !== "admin" && profile.rol !== "adulto") {
    await supabase.auth.signOut();
    return {
      error:
        "Esta cuenta es de joven. El backoffice es solo para adultos y administradores.",
    };
  }

  redirect(redirectTo === "/" ? homeForRole(profile.rol) : redirectTo);
}
