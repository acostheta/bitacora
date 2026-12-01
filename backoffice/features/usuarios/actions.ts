"use server";

import { revalidatePath } from "next/cache";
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
import type { Profile, Rol } from "@/lib/types";

function readBaseFields(formData: FormData) {
  return {
    nombres: String(formData.get("nombres") ?? ""),
    apellidos: String(formData.get("apellidos") ?? ""),
    email: String(formData.get("email") ?? ""),
    fecha_nacimiento: String(formData.get("fecha_nacimiento") ?? ""),
    rol: String(formData.get("rol") ?? "joven"),
    rama: String(formData.get("rama") ?? ""),
    subgrupo_id: String(formData.get("subgrupo_id") ?? ""),
    activo: String(formData.get("activo") ?? "false"),
  };
}

function profilePayload(values: {
  nombres: string;
  apellidos: string;
  email: string;
  fecha_nacimiento: string;
  rol: Rol;
  rama: string;
  subgrupo_id: string;
  activo: boolean;
}) {
  return {
    nombres: values.nombres,
    apellidos: values.apellidos,
    email: values.email,
    fecha_nacimiento: values.fecha_nacimiento || null,
    rol: values.rol,
    rama: values.rol === "admin" ? null : values.rama || null,
    subgrupo_id: values.subgrupo_id || null,
    activo: values.activo,
  };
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
      error: "Revisá los campos marcados.",
      fieldErrors: fieldErrorsFrom(parsed.error),
    };
  }

  const values = parsed.data;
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
          "No se pudo crear el perfil. Se revirtió el alta en Auth.",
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
      rama: values.rol === "admin" ? null : values.rama || null,
      activo: values.activo,
    },
  });

  revalidatePath("/usuarios");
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

  return updateUserAsAdmin(session.profile, formData);
}

async function updateUserAsAdmin(
  actor: Profile,
  formData: FormData,
): Promise<UserFormState> {
  if (actor.rol !== "admin") {
    return { error: "No tenés permiso para esta acción." };
  }

  const parsed = updateUserSchema.safeParse({
    ...readBaseFields(formData),
    id: String(formData.get("id") ?? ""),
  });

  if (!parsed.success) {
    return {
      error: "Revisá los campos marcados.",
      fieldErrors: fieldErrorsFrom(parsed.error),
    };
  }

  const values = parsed.data;
  const target = await getProfileById(values.id);

  if (!target) {
    return { error: "El usuario no existe o no tenés acceso." };
  }

  if (values.id === actor.id) {
    if (values.rol !== "admin" || !values.activo) {
      return {
        error:
          "No podés quitarte el rol de administrador ni desactivar tu propia cuenta.",
      };
    }
  }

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
        rama: target.rama,
        subgrupo_id: target.subgrupo_id,
        activo: target.activo,
        email: target.email,
      },
      despues: {
        rol: values.rol,
        rama: values.rol === "admin" ? null : values.rama || null,
        subgrupo_id: values.subgrupo_id || null,
        activo: values.activo,
        email: values.email,
      },
    },
  });

  revalidatePath("/usuarios");
  revalidatePath(`/usuarios/${values.id}`);
  revalidatePath("/");

  return { error: null, success: "Cambios guardados." };
}

async function updateUserAsAdult(
  actor: Profile,
  formData: FormData,
): Promise<UserFormState> {
  const parsed = adultUpdateSchema.safeParse({
    id: String(formData.get("id") ?? ""),
    activo: String(formData.get("activo") ?? "false"),
    subgrupo_id: String(formData.get("subgrupo_id") ?? ""),
  });

  if (!parsed.success) {
    return {
      error: "Revisá los campos marcados.",
      fieldErrors: fieldErrorsFrom(parsed.error),
    };
  }

  const values = parsed.data;
  const target = await getProfileById(values.id);

  if (!target || target.rol !== "joven" || target.rama !== actor.rama) {
    return { error: "Ese joven no pertenece a tu rama." };
  }

  if (
    values.subgrupo_id !== "" &&
    target.rama !== "tropa" &&
    target.rama !== "comunidad"
  ) {
    return { error: "Esta rama no admite subgrupo." };
  }

  const supabase = await createClient();
  const { error } = await supabase
    .from("profiles")
    .update({
      activo: values.activo,
      subgrupo_id: values.subgrupo_id || null,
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
      antes: { activo: target.activo, subgrupo_id: target.subgrupo_id },
      despues: {
        activo: values.activo,
        subgrupo_id: values.subgrupo_id || null,
      },
    },
  });

  revalidatePath("/usuarios");
  revalidatePath(`/usuarios/${values.id}`);
  revalidatePath("/");

  return { error: null, success: "Cambios guardados." };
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
      error: "Revisá la contraseña.",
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
    success: "Contraseña actualizada. Compartila por un canal seguro.",
  };
}
