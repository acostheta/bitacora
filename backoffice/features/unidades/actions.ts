"use server";

import { revalidatePath, updateTag } from "next/cache";
import { redirect } from "next/navigation";

import { recordAudit } from "@/features/auditoria/audit";
import {
  equipoSchema,
  unidadFieldErrors,
  unidadSchema,
  updateEquipoSchema,
  updateUnidadSchema,
  type UnidadFormState,
} from "@/features/unidades/schema";
import {
  getEquipo,
  getUnidad,
  tipoEquipoParaRama,
} from "@/features/unidades/queries";
import { requireAdmin, requireUnitManager } from "@/lib/auth/session";
import { humanizeDbError } from "@/lib/errors";
import { createClient } from "@/lib/supabase/server";

export async function createUnidadAction(
  _prevState: UnidadFormState,
  formData: FormData,
): Promise<UnidadFormState> {
  const { profile: actor } = await requireAdmin();

  const parsed = unidadSchema.safeParse({
    tipo: String(formData.get("tipo") ?? ""),
    nombre: String(formData.get("nombre") ?? ""),
    lugar_reunion: String(formData.get("lugar_reunion") ?? ""),
    hora_reunion: String(formData.get("hora_reunion") ?? ""),
    dia_reunion: String(formData.get("dia_reunion") ?? "sabado"),
  });

  if (!parsed.success) {
    return {
      error: "Revisa los campos marcados.",
      fieldErrors: unidadFieldErrors(parsed.error),
    };
  }

  const esSoporte = parsed.data.tipo === "soporte";
  const supabase = await createClient();
  const { data, error } = await supabase
    .from("unidades")
    .insert({
      nombre: parsed.data.nombre,
      tipo: esSoporte ? null : parsed.data.tipo,
      es_staff: esSoporte,
      lugar_reunion: parsed.data.lugar_reunion || null,
      hora_reunion: parsed.data.hora_reunion || null,
      dia_reunion: parsed.data.dia_reunion,
    })
    .select("id")
    .single();

  if (error || !data) {
    return {
      error: humanizeDbError(
        error?.message ?? "No se pudo crear la unidad.",
      ),
    };
  }

  await recordAudit({
    actor,
    accion: "unidad.crear",
    entidad: "unidades",
    entidadId: data.id,
    detalle: {
      nombre: parsed.data.nombre,
      tipo: parsed.data.tipo,
    },
  });

  revalidatePath("/unidades");
  updateTag("unidades");
  revalidatePath("/");
  redirect(`/unidades/${data.id}?ok=1`);
}

export async function updateUnidadAction(
  _prevState: UnidadFormState,
  formData: FormData,
): Promise<UnidadFormState> {
  const { profile: actor } = await requireAdmin();

  const parsed = updateUnidadSchema.safeParse({
    id: String(formData.get("id") ?? ""),
    nombre: String(formData.get("nombre") ?? ""),
    lugar_reunion: String(formData.get("lugar_reunion") ?? ""),
    hora_reunion: String(formData.get("hora_reunion") ?? ""),
    dia_reunion: String(formData.get("dia_reunion") ?? "sabado"),
  });

  if (!parsed.success) {
    return {
      error: "Revisa los campos marcados.",
      fieldErrors: unidadFieldErrors(parsed.error),
    };
  }

  const unidad = await getUnidad(parsed.data.id, actor);
  if (!unidad || unidad.es_staff) {
    return { error: "La unidad no existe o no se puede editar." };
  }

  const supabase = await createClient();
  const { error } = await supabase
    .from("unidades")
    .update({
      nombre: parsed.data.nombre,
      lugar_reunion: parsed.data.lugar_reunion || null,
      hora_reunion: parsed.data.hora_reunion || null,
      dia_reunion: parsed.data.dia_reunion,
    })
    .eq("id", parsed.data.id);

  if (error) {
    return { error: humanizeDbError(error.message) };
  }

  await recordAudit({
    actor,
    accion: "unidad.actualizar",
    entidad: "unidades",
    entidadId: parsed.data.id,
    detalle: {
      antes: { nombre: unidad.nombre },
      despues: { nombre: parsed.data.nombre },
    },
  });

  revalidatePath("/unidades");
  updateTag("unidades");
  revalidatePath(`/unidades/${parsed.data.id}`);
  return { error: null, success: "Unidad actualizada." };
}

export async function deleteUnidadAction(formData: FormData) {
  const { profile: actor } = await requireAdmin();
  const id = String(formData.get("id") ?? "");
  const unidad = id ? await getUnidad(id, actor) : null;

  if (!unidad || unidad.es_staff) {
    redirect("/unidades?error=La%20unidad%20no%20se%20puede%20eliminar.");
  }

  const supabase = await createClient();
  const { count } = await supabase
    .from("profiles")
    .select("id", { count: "exact", head: true })
    .eq("unidad_id", unidad.id);

  if ((count ?? 0) > 0) {
    redirect(
      `/unidades/${unidad.id}?error=${encodeURIComponent(
        `No se puede eliminar: la unidad tiene ${count} miembro(s).`,
      )}`,
    );
  }

  const { error } = await supabase
    .from("unidades")
    .delete()
    .eq("id", unidad.id);

  if (error) {
    redirect(
      `/unidades/${unidad.id}?error=${encodeURIComponent(
        humanizeDbError(error.message),
      )}`,
    );
  }

  await recordAudit({
    actor,
    accion: "unidad.eliminar",
    entidad: "unidades",
    entidadId: unidad.id,
    detalle: { nombre: unidad.nombre, tipo: unidad.tipo },
  });

  revalidatePath("/unidades");
  updateTag("unidades");
  revalidatePath("/");
  redirect("/unidades?ok=1");
}

export async function createEquipoAction(
  _prevState: UnidadFormState,
  formData: FormData,
): Promise<UnidadFormState> {
  const { profile: actor } = await requireUnitManager();
  const unidadId = String(formData.get("unidad_id") ?? "");

  const unidad = await getUnidad(unidadId, actor);
  if (!unidad) {
    return { error: "La unidad no existe o no tienes acceso." };
  }

  const parsed = equipoSchema.safeParse({
    nombre: String(formData.get("nombre") ?? ""),
  });

  if (!parsed.success) {
    return {
      error: "Revisa el nombre.",
      fieldErrors: unidadFieldErrors(parsed.error),
    };
  }

  const supabase = await createClient();
  const { data, error } = await supabase
    .from("subgrupos")
    .insert({
      unidad_id: unidad.id,
      nombre: parsed.data.nombre,
      tipo: tipoEquipoParaRama(unidad.tipo),
      rama: unidad.es_staff ? null : unidad.tipo,
      es_sin_asignar: false,
    })
    .select("id")
    .single();

  if (error || !data) {
    return {
      error: humanizeDbError(
        error?.message ?? "No se pudo crear el equipo.",
      ),
    };
  }

  await recordAudit({
    actor,
    accion: "equipo.crear",
    entidad: "subgrupos",
    entidadId: data.id,
    detalle: {
      unidad_id: unidad.id,
      nombre: parsed.data.nombre,
      rama: unidad.tipo,
    },
  });

  revalidatePath(`/unidades/${unidad.id}`);
  updateTag("unidades");
  return { error: null, success: "Equipo creado." };
}

export async function updateEquipoAction(
  _prevState: UnidadFormState,
  formData: FormData,
): Promise<UnidadFormState> {
  const { profile: actor } = await requireUnitManager();

  const parsed = updateEquipoSchema.safeParse({
    id: String(formData.get("id") ?? ""),
    nombre: String(formData.get("nombre") ?? ""),
  });

  if (!parsed.success) {
    return {
      error: "Revisa el nombre.",
      fieldErrors: unidadFieldErrors(parsed.error),
    };
  }

  const equipo = await getEquipo(parsed.data.id);
  if (!equipo) {
    return { error: "El equipo no existe." };
  }

  const unidad = await getUnidad(equipo.unidad_id, actor);
  if (!unidad) {
    return { error: "No tienes acceso a esa unidad." };
  }

  if (equipo.es_sin_asignar) {
    return { error: "El equipo Sin asignar no se puede renombrar." };
  }

  const supabase = await createClient();
  const { error } = await supabase
    .from("subgrupos")
    .update({ nombre: parsed.data.nombre })
    .eq("id", equipo.id);

  if (error) {
    return { error: humanizeDbError(error.message) };
  }

  await recordAudit({
    actor,
    accion: "equipo.actualizar",
    entidad: "subgrupos",
    entidadId: equipo.id,
    detalle: {
      unidad_id: equipo.unidad_id,
      antes: { nombre: equipo.nombre },
      despues: { nombre: parsed.data.nombre },
    },
  });

  revalidatePath(`/unidades/${equipo.unidad_id}`);
  updateTag("unidades");
  return { error: null, success: "Equipo actualizado." };
}

export async function deleteEquipoAction(formData: FormData) {
  const { profile: actor } = await requireUnitManager();
  const id = String(formData.get("id") ?? "");
  const equipo = id ? await getEquipo(id) : null;

  if (!equipo) {
    redirect("/unidades?error=El%20equipo%20no%20existe.");
  }

  const unidad = await getUnidad(equipo.unidad_id, actor);
  if (!unidad) {
    redirect("/unidades?error=No%20ten%C3%A9s%20acceso%20a%20esa%20unidad.");
  }

  if (equipo.es_sin_asignar) {
    redirect(
      `/unidades/${unidad.id}?error=${encodeURIComponent(
        "El equipo Sin asignar no se puede eliminar.",
      )}`,
    );
  }

  const supabase = await createClient();
  const { error } = await supabase
    .from("subgrupos")
    .delete()
    .eq("id", equipo.id);

  if (error) {
    redirect(
      `/unidades/${unidad.id}?error=${encodeURIComponent(
        humanizeDbError(error.message),
      )}`,
    );
  }

  await recordAudit({
    actor,
    accion: "equipo.eliminar",
    entidad: "subgrupos",
    entidadId: equipo.id,
    detalle: {
      unidad_id: unidad.id,
      nombre: equipo.nombre,
    },
  });

  revalidatePath(`/unidades/${unidad.id}`);
  updateTag("unidades");
  revalidatePath("/");
  redirect(`/unidades/${unidad.id}?ok=1`);
}
