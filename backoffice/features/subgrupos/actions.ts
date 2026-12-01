"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";

import { recordAudit } from "@/features/auditoria/audit";
import {
  subgrupoFieldErrors,
  subgrupoSchema,
  tipoForRama,
  updateSubgrupoSchema,
  type SubgrupoFormState,
} from "@/features/subgrupos/schema";
import { getSubgrupoById } from "@/features/subgrupos/queries";
import { requireStaff } from "@/lib/auth/session";
import { humanizeDbError } from "@/lib/errors";
import { createClient } from "@/lib/supabase/server";
import type { Profile } from "@/lib/types";

function resolveRama(
  actor: Profile,
  requested: string,
): { rama: "tropa" | "comunidad" } | { error: string } {
  if (actor.rol === "admin") {
    if (requested !== "tropa" && requested !== "comunidad") {
      return { error: "Elegí Tropa o Comunidad." };
    }
    return { rama: requested };
  }

  if (actor.rama === "tropa" || actor.rama === "comunidad") {
    if (requested && requested !== actor.rama) {
      return { error: "Solo podés gestionar subgrupos de tu rama." };
    }
    return { rama: actor.rama };
  }

  return { error: "Tu rama no tiene subgrupos." };
}

export async function createSubgrupoAction(
  _prevState: SubgrupoFormState,
  formData: FormData,
): Promise<SubgrupoFormState> {
  const { profile: actor } = await requireStaff();

  const parsed = subgrupoSchema.safeParse({
    nombre: String(formData.get("nombre") ?? ""),
    rama: String(formData.get("rama") ?? ""),
  });

  if (!parsed.success) {
    return {
      error: "Revisá los campos marcados.",
      fieldErrors: subgrupoFieldErrors(parsed.error),
    };
  }

  const resolved = resolveRama(actor, parsed.data.rama);
  if ("error" in resolved) {
    return { error: resolved.error };
  }

  const supabase = await createClient();
  const { data, error } = await supabase
    .from("subgrupos")
    .insert({
      nombre: parsed.data.nombre,
      rama: resolved.rama,
      tipo: tipoForRama(resolved.rama),
    })
    .select("id")
    .single();

  if (error || !data) {
    return { error: humanizeDbError(error?.message) };
  }

  await recordAudit({
    actor,
    accion: "subgrupo.crear",
    entidad: "subgrupos",
    entidadId: data.id,
    detalle: { nombre: parsed.data.nombre, rama: resolved.rama },
  });

  revalidatePath("/subgrupos");
  revalidatePath("/");
  return { error: null, success: "Subgrupo creado." };
}

export async function updateSubgrupoAction(
  _prevState: SubgrupoFormState,
  formData: FormData,
): Promise<SubgrupoFormState> {
  const { profile: actor } = await requireStaff();

  const parsed = updateSubgrupoSchema.safeParse({
    id: String(formData.get("id") ?? ""),
    nombre: String(formData.get("nombre") ?? ""),
    rama: String(formData.get("rama") ?? ""),
  });

  if (!parsed.success) {
    return {
      error: "Revisá los campos marcados.",
      fieldErrors: subgrupoFieldErrors(parsed.error),
    };
  }

  const target = await getSubgrupoById(parsed.data.id);
  if (!target) {
    return { error: "El subgrupo no existe o no tenés acceso." };
  }

  if (actor.rol === "adulto" && target.rama !== actor.rama) {
    return { error: "Solo podés gestionar subgrupos de tu rama." };
  }

  const resolved = resolveRama(actor, parsed.data.rama);
  if ("error" in resolved) {
    return { error: resolved.error };
  }

  const supabase = await createClient();
  const { error } = await supabase
    .from("subgrupos")
    .update({
      nombre: parsed.data.nombre,
      rama: resolved.rama,
      tipo: tipoForRama(resolved.rama),
    })
    .eq("id", parsed.data.id);

  if (error) {
    return { error: humanizeDbError(error.message) };
  }

  await recordAudit({
    actor,
    accion: "subgrupo.actualizar",
    entidad: "subgrupos",
    entidadId: parsed.data.id,
    detalle: {
      antes: { nombre: target.nombre, rama: target.rama },
      despues: { nombre: parsed.data.nombre, rama: resolved.rama },
    },
  });

  revalidatePath("/subgrupos");
  revalidatePath(`/subgrupos/${parsed.data.id}`);
  revalidatePath("/");
  return { error: null, success: "Cambios guardados." };
}

export async function deleteSubgrupoAction(formData: FormData) {
  const { profile: actor } = await requireStaff();
  const id = String(formData.get("id") ?? "");

  if (!id) {
    redirect("/subgrupos?error=Subgrupo%20inv%C3%A1lido.");
  }

  const target = await getSubgrupoById(id);
  if (!target) {
    redirect("/subgrupos?error=El%20subgrupo%20no%20existe.");
  }

  if (actor.rol === "adulto" && target.rama !== actor.rama) {
    redirect("/subgrupos?error=No%20ten%C3%A9s%20permiso%20sobre%20ese%20subgrupo.");
  }

  const supabase = await createClient();
  const { error } = await supabase.from("subgrupos").delete().eq("id", id);

  if (error) {
    redirect(
      `/subgrupos/${id}?error=${encodeURIComponent(humanizeDbError(error.message))}`,
    );
  }

  await recordAudit({
    actor,
    accion: "subgrupo.eliminar",
    entidad: "subgrupos",
    entidadId: id,
    detalle: { nombre: target.nombre, rama: target.rama },
  });

  revalidatePath("/subgrupos");
  revalidatePath("/");
  redirect("/subgrupos?ok=1");
}
