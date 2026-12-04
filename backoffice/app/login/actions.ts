"use server";

import { redirect } from "next/navigation";

import { safeRedirect } from "@/lib/auth/redirects";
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
    .select(
      "rol, activo, es_lider, unidad:unidades(id, nombre, es_staff)",
    )
    .eq("id", user.id)
    .maybeSingle<{
      rol: string;
      activo: boolean;
      es_lider: boolean;
      unidad: { id: string; nombre: string; es_staff: boolean } | null;
    }>();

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

  const esLider = profile.rol === "joven" && profile.es_lider;

  if (profile.rol !== "admin" && profile.rol !== "adulto" && !esLider) {
    await supabase.auth.signOut();
    return {
      error:
        "Esta cuenta no puede entrar al backoffice. Solo administradores, adultos y jóvenes líderes.",
    };
  }

  if (profile.rol !== "admin" && profile.unidad?.es_staff) {
    await supabase.auth.signOut();
    return {
      error: "Esta cuenta pertenece a Staff y no tiene acceso al backoffice.",
    };
  }

  redirect(
    redirectTo === "/"
      ? profile.rol === "adulto"
        ? "/evidencias"
        : "/"
      : redirectTo,
  );
}
