"use server";

import { revalidatePath, updateTag } from "next/cache";
import { redirect } from "next/navigation";

import { recordAudit } from "@/features/auditoria/audit";
import { getProfileById } from "@/features/usuarios/queries";
import {
  adultUpdateSchema,
  createUserSchema,
  fieldErrorsFrom,
  passwordSchema,
  updateUserSchema,
  type UserFormState,
} from "@/features/usuarios/schema";
import { requireAdmin, requireStaff } from "@/lib/auth/session";
import { humanizeAuthError, humanizeDbError } from "@/lib/errors";
import { createAdminClient } from "@/lib/supabase/admin";
import { createClient } from "@/lib/supabase/server";
import { puedeSerLider, type Rama } from "@/lib/types";

type UnidadInfo = {
  id: string;
  nombre: string;
  tipo: Rama | null;
  es_staff: boolean;
};

type EquipoInfo = {
  id: string;
  nombre: string;
  unidad_id: string;
  es_sin_asignar: boolean;
};

function readBaseFields(formData: FormData) {
  return {
    nombres: String(formData.get("nombres") ?? ""),
    apellidos: String(formData.get("apellidos") ?? ""),
    email: String(formData.get("email") ?? ""),
    fecha_nacimiento: String(formData.get("fecha_nacimiento") ?? ""),
    rol: String(formData.get("rol") ?? "joven"),
    unidad_id: String(formData.get("unidad_id") ?? ""),
    subgrupo_id: String(formData.get("subgrupo_id") ?? ""),
    es_lider: String(formData.get("es_lider") ?? "false"),
    activo: String(formData.get("activo") ?? "false"),
  };
}

async function fetchUnidad(id: string): Promise<UnidadInfo | null> {
  const supabase = await createClient();
  const { data } = await supabase
    .from("unidades")
    .select("id, nombre, tipo, es_staff")
    .eq("id", id)
    .maybeSingle();

  return (data as UnidadInfo | null) ?? null;
}

async function fetchEquipo(id: string): Promise<EquipoInfo | null> {
  const supabase = await createClient();
  const { data } = await supabase
    .from("subgrupos")
    .select("id, nombre, unidad_id, es_sin_asignar")
    .eq("id", id)
    .maybeSingle();

  return (data as EquipoInfo | null) ?? null;
}

function profilePayload(values: {
  nombres: string;
  apellidos: string;
  email: string;
  fecha_nacimiento: string;
  rol: "admin" | "adulto" | "joven";
  unidad_id: string;
  subgrupo_id: string;
  es_lider: boolean;
  activo: boolean;
}) {
  return {
    nombres: values.nombres,
    apellidos: values.apellidos,
    email: values.email,
    fecha_nacimiento: values.fecha_nacimiento || null,
    rol: values.rol,
    unidad_id: values.unidad_id,
    subgrupo_id: values.subgrupo_id || null,
    es_lider: values.es_lider,
    activo: values.activo,
  };
}

async function validarUnidadEquipo(values: {
  rol: "admin" | "adulto" | "joven";
  unidad_id: string;
  subgrupo_id: string;
  es_lider: boolean;
}): Promise<{ error?: string; unidad?: UnidadInfo; equipo?: EquipoInfo }> {
  const unidad = await fetchUnidad(values.unidad_id);
  if (!unidad) return { error: "La unidad no existe." };

  if (values.rol === "admin" && !unidad.es_staff) {
    return { error: "Los administradores pertenecen a la unidad Staff." };
  }

  if (values.rol !== "joven") {
    if (values.subgrupo_id !== "") {
      return { error: "Solo los jÃ³venes tienen pequeÃ±o equipo." };
    }
    if (values.es_lider) {
      return { error: "Solo los jÃ³venes pueden ser lÃ­deres." };
    }
    return { unidad };
  }

  if (!values.subgrupo_id) {
    return { error: "El joven debe tener un pequeÃ±o equipo." };
  }

  const equipo = await fetchEquipo(values.subgrupo_id);
  if (!equipo || equipo.unidad_id !== unidad.id) {
    return { error: "El equipo no pertenece a la unidad elegida." };
  }

  if (values.es_lider) {
    if (unidad.es_staff || !puedeSerLider(unidad.tipo)) {
      return {
        error:
          "Solo los jÃ³venes de Tropa y Comunidad pueden ser lÃ­deres.",
      };
    }
  }

  return { unidad, equipo };
}

export async function createUserAction(
  _prevState: UserFormState,
  formData: FormData,
): Promise<UserFormState> {
  const { profile: actor } = await requireAdmin();

  const parsed = createUserSchema.safeParse({
    ...readBaseFields(formData),
    password: String(formData.get("password") ?? ""),
  });

  if (!parsed.success) {
    return {
      error: "Revisa los campos marcados.",
      fieldErrors: fieldErrorsFrom(parsed.error),
    };
  }

  const values = parsed.data;
  const validacion = await validarUnidadEquipo(values);
  if (validacion.error) return { error: validacion.error };

  const admin = createAdminClient();

  const { data: created, error: authError } = await admin.auth.admin.createUser({
    email: values.email,
    password: values.password,
    email_confirm: true,
    user_metadata: {
      nombres: values.nombres,
      apellidos: values.apellidos,
    },
  });

  if (authError || !created.user) {
    return { error: humanizeAuthError(authError?.message) };
  }

  const { data: updated, error: profileError } = await admin
    .from("profiles")
    .update(profilePayload(values))
    .eq("id", created.user.id)
    .select("id");

  if (profileError || !updated || updated.length === 0) {
    await admin.auth.admin.deleteUser(created.user.id);
    return {
      error: humanizeDbError(
        profileError?.message ??
          "No se pudo crear el perfil. Se revirtiÃ³ el alta en Auth.",
      ),
    };
  }

  await recordAudit({
    actor,
    accion: "usuario.crear",
    entidad: "profiles",
    entidadId: created.user.id,
    detalle: {
      email: values.email,
      rol: values.rol,
      unidad_id: values.unidad_id,
      subgrupo_id: values.subgrupo_id || null,
      es_lider: values.es_lider,
      activo: values.activo,
    },
  });

  revalidatePath("/usuarios");
  revalidatePath("/unidades");
  updateTag("unidades");
  revalidatePath("/");
  redirect(`/usuarios/${created.user.id}?creado=1`);
}

export async function updateUserAction(
  _prevState: UserFormState,
  formData: FormData,
): Promise<UserFormState> {
  const session = await requireStaff();

  if (session.profile.rol === "adulto") {
    return updateUserAsAdult(session.profile, formData);
  }

  if (session.profile.rol === "joven") {
    return { error: "Los lÃ­deres no pueden editar usuarios." };
  }

  return updateUserAsAdmin(session.profile, formData);
}

async function updateUserAsAdmin(
  actor: NonNullable<Awaited<ReturnType<typeof requireStaff>>["profile"]>,
  formData: FormData,
): Promise<UserFormState> {
  if (actor.rol !== "admin") {
    return { error: "No tienes permiso para esta acciÃ³n." };
  }

  const parsed = updateUserSchema.safeParse({
    ...readBaseFields(formData),
    id: String(formData.get("id") ?? ""),
  });

  if (!parsed.success) {
    return {
      error: "Revisa los campos marcados.",
      fieldErrors: fieldErrorsFrom(parsed.error),
    };
  }

  const values = parsed.data;
  const target = await getProfileById(values.id);

  if (!target) {
    return { error: "El usuario no existe o no tienes acceso." };
  }

  if (values.id === actor.id) {
    if (
      values.rol !== "admin" ||
      !values.activo ||
      values.es_lider ||
      values.subgrupo_id !== ""
    ) {
      return {
        error:
          "No puedes quitarte el rol de administrador ni desactivar tu propia cuenta.",
      };
    }
  }

  const validacion = await validarUnidadEquipo(values);
  if (validacion.error) return { error: validacion.error };

  if (values.email !== target.email) {
    const admin = createAdminClient();
    const { error: authError } = await admin.auth.admin.updateUserById(
      values.id,
      { email: values.email, email_confirm: true },
    );

    if (authError) {
      return { error: humanizeAuthError(authError.message) };
    }
  }

  const supabase = await createClient();
  const { error } = await supabase
    .from("profiles")
    .update(profilePayload(values))
    .eq("id", values.id);

  if (error) {
    return { error: humanizeDbError(error.message) };
  }

  await recordAudit({
    actor,
    accion: "usuario.actualizar",
    entidad: "profiles",
    entidadId: values.id,
    detalle: {
      antes: {
        rol: target.rol,
        unidad_id: target.unidad_id,
        subgrupo_id: target.subgrupo_id,
        es_lider: target.es_lider,
        activo: target.activo,
        email: target.email,
      },
      despues: {
        rol: values.rol,
        unidad_id: values.unidad_id,
        subgrupo_id: values.subgrupo_id || null,
        es_lider: values.es_lider,
        activo: values.activo,
        email: values.email,
      },
    },
  });

  revalidatePath("/usuarios");
  revalidatePath(`/usuarios/${values.id}`);
  revalidatePath("/unidades");
  updateTag("unidades");
  revalidatePath(`/unidades/${values.unidad_id}`);
  revalidatePath("/");

  return { error: null, success: "Cambios guardados." };
}

async function updateUserAsAdult(
  actor: NonNullable<Awaited<ReturnType<typeof requireStaff>>["profile"]>,
  formData: FormData,
): Promise<UserFormState> {
  const parsed = adultUpdateSchema.safeParse({
    id: String(formData.get("id") ?? ""),
    activo: String(formData.get("activo") ?? "false"),
    subgrupo_id: String(formData.get("subgrupo_id") ?? ""),
    es_lider: String(formData.get("es_lider") ?? "false"),
  });

  if (!parsed.success) {
    return {
      error: "Revisa los campos marcados.",
      fieldErrors: fieldErrorsFrom(parsed.error),
    };
  }

  const values = parsed.data;
  const target = await getProfileById(values.id);

  if (
    !target ||
    target.rol !== "joven" ||
    target.unidad_id !== actor.unidad_id
  ) {
    return { error: "Ese joven no pertenece a tu unidad." };
  }

  const ramaJoven = target.unidad?.tipo ?? target.rama;
  if (values.es_lider && !puedeSerLider(ramaJoven)) {
    return { error: "Solo Tropa y Comunidad tienen roles de liderazgo." };
  }

  const equipo = await fetchEquipo(values.subgrupo_id);
  if (!equipo || equipo.unidad_id !== actor.unidad_id) {
    return { error: "El equipo no pertenece a tu unidad." };
  }

  const supabase = await createClient();
  const { error } = await supabase
    .from("profiles")
    .update({
      activo: values.activo,
      subgrupo_id: equipo.id,
      es_lider: values.es_lider,
    })
    .eq("id", values.id);

  if (error) {
    return { error: humanizeDbError(error.message) };
  }

  await recordAudit({
    actor,
    accion: "usuario.actualizar_adulto",
    entidad: "profiles",
    entidadId: values.id,
    detalle: {
      antes: {
        activo: target.activo,
        subgrupo_id: target.subgrupo_id,
        es_lider: target.es_lider,
      },
      despues: {
        activo: values.activo,
        subgrupo_id: equipo.id,
        es_lider: values.es_lider,
      },
    },
  });

  revalidatePath("/usuarios");
  revalidatePath(`/usuarios/${values.id}`);
  revalidatePath("/unidades");
  updateTag("unidades");
  revalidatePath("/");

  return { error: null, success: "Cambios guardados." };
}

export async function assignTeamAction(
  _prevState: UserFormState,
  formData: FormData,
): Promise<UserFormState> {
  const session = await requireStaff();
  const actor = session.profile;

  if (actor.rol === "joven") {
    return { error: "Los líderes no pueden asignar equipos." };
  }

  const userId = String(formData.get("id") ?? "");
  const subgrupoId = String(formData.get("subgrupo_id") ?? "");
  if (!userId || !subgrupoId) {
    return { error: "Elige un equipo." };
  }

  const target = await getProfileById(userId);
  if (!target || target.rol !== "joven") {
    return { error: "Solo los jóvenes se asignan a un equipo." };
  }

  if (
    actor.rol === "adulto" &&
    target.unidad_id !== actor.unidad_id
  ) {
    return { error: "Ese joven no pertenece a tu unidad." };
  }

  const equipo = await fetchEquipo(subgrupoId);
  if (!equipo || equipo.unidad_id !== target.unidad_id) {
    return { error: "El equipo no pertenece a la unidad del joven." };
  }

  if (equipo.id === target.subgrupo_id) {
    return { error: null, success: "Sin cambios." };
  }

  const supabase = await createClient();
  const { data, error } = await supabase
    .from("profiles")
    .update({ subgrupo_id: equipo.id })
    .eq("id", target.id)
    .select("id");

  if (error) {
    return { error: humanizeDbError(error.message) };
  }
  if (!data || data.length === 0) {
    return { error: "No se pudo actualizar el equipo." };
  }

  await recordAudit({
    actor,
    accion: "usuario.asignar_equipo",
    entidad: "profiles",
    entidadId: target.id,
    detalle: {
      antes: { subgrupo_id: target.subgrupo_id },
      despues: { subgrupo_id: equipo.id },
    },
  });

  revalidatePath("/usuarios");
  revalidatePath(`/usuarios/${target.id}`);
  revalidatePath("/unidades");
  revalidatePath(`/unidades/${target.unidad_id}`);
  updateTag("unidades");

  return { error: null, success: "Equipo actualizado." };
}

export async function resetPasswordAction(
  _prevState: UserFormState,
  formData: FormData,
): Promise<UserFormState> {
  const { profile: actor } = await requireAdmin();

  const parsed = passwordSchema.safeParse({
    id: String(formData.get("id") ?? ""),
    password: String(formData.get("password") ?? ""),
  });

  if (!parsed.success) {
    return {
      error: "Revisa la contraseÃ±a.",
      fieldErrors: fieldErrorsFrom(parsed.error),
    };
  }

  const target = await getProfileById(parsed.data.id);
  if (!target) {
    return { error: "El usuario no existe." };
  }

  const admin = createAdminClient();
  const { error } = await admin.auth.admin.updateUserById(parsed.data.id, {
    password: parsed.data.password,
  });

  if (error) {
    return { error: humanizeAuthError(error.message) };
  }

  await recordAudit({
    actor,
    accion: "usuario.reset_password",
    entidad: "auth.users",
    entidadId: parsed.data.id,
    detalle: { email: target.email },
  });

  return {
    error: null,
    success: "ContraseÃ±a actualizada. Compartila por un canal seguro.",
  };
}
