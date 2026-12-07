"use server";

import { revalidatePath, updateTag } from "next/cache";
import { redirect } from "next/navigation";

import { recordAudit } from "@/features/auditoria/audit";
import {
  catalogoFieldErrors,
  etapaSchema,
  indicadorSchema,
  pruebaSchema,
  updateEtapaSchema,
  updateIndicadorSchema,
  updatePruebaSchema,
  type CatalogoFormState,
} from "@/features/catalogo/schema";
import {
  getEtapaById,
  getIndicadorById,
  getPruebaById,
} from "@/features/catalogo/queries";
import { requireAdmin } from "@/lib/auth/session";
import { humanizeDbError } from "@/lib/errors";
import { createAdminClient } from "@/lib/supabase/admin";
import { createClient } from "@/lib/supabase/server";
import { isRamaCatalogo, type RamaCatalogo } from "@/lib/types";

function etapaPayload(values: {
  codigo: string;
  nombre: string;
  descripcion: string;
  orden: number;
  es_maxima_insignia: boolean;
  insignia_asset: string;
  basicos_requeridos: number;
  opcionales_requeridos: number;
  personales_requeridos: number;
  indicadores_requeridos: number;
}) {
  return {
    codigo: values.codigo,
    nombre: values.nombre,
    descripcion: values.descripcion || null,
    orden: values.orden,
    es_maxima_insignia: values.es_maxima_insignia,
    insignia_asset: values.insignia_asset || null,
    basicos_requeridos: values.basicos_requeridos,
    opcionales_requeridos: values.opcionales_requeridos,
    personales_requeridos: values.personales_requeridos,
    indicadores_requeridos: values.indicadores_requeridos,
  };
}

function pruebaPayload(values: {
  grupo: string;
  nombre: string;
  descripcion: string;
  tipo: "basico" | "opcional";
  orden: number;
  grupo_orden: number;
  grupo_minimo: number;
}) {
  return {
    grupo: values.grupo,
    nombre: values.nombre,
    descripcion: values.descripcion,
    tipo: values.tipo,
    orden: values.orden,
    grupo_orden: values.grupo_orden,
    grupo_minimo: values.grupo_minimo,
  };
}

async function countEvidenciasPorPrueba(pruebaId: string) {
  const admin = createAdminClient();
  const { count } = await admin
    .from("evidencias")
    .select("id", { count: "exact", head: true })
    .eq("prueba_id", pruebaId);
  return count ?? 0;
}

async function countEvidenciasPorEtapa(etapaId: string) {
  const admin = createAdminClient();
  const { data: pruebas } = await admin
    .from("pruebas")
    .select("id")
    .eq("etapa_id", etapaId);

  const ids = (pruebas ?? []).map((row) => row.id as string);
  let total = 0;

  if (ids.length > 0) {
    const { count } = await admin
      .from("evidencias")
      .select("id", { count: "exact", head: true })
      .in("prueba_id", ids);
    total += count ?? 0;
  }

  const { count: clanCount } = await admin
    .from("evidencias")
    .select("id", { count: "exact", head: true })
    .eq("clan_etapa_id", etapaId);
  total += clanCount ?? 0;

  return total;
}

function etapaHref(rama: RamaCatalogo, etapaId: string) {
  return `/catalogo/${rama}/${etapaId}`;
}

function etapaErrorHref(rama: RamaCatalogo, etapaId: string, message: string) {
  return `${etapaHref(rama, etapaId)}?error=${encodeURIComponent(message)}`;
}

export async function createEtapaAction(
  _prevState: CatalogoFormState,
  formData: FormData,
): Promise<CatalogoFormState> {
  const { profile: actor } = await requireAdmin();
  const rama = String(formData.get("rama") ?? "");

  if (!isRamaCatalogo(rama)) {
    return { error: "La rama del catÃ¡logo no es vÃ¡lida." };
  }

  const parsed = etapaSchema.safeParse({
    codigo: String(formData.get("codigo") ?? ""),
    nombre: String(formData.get("nombre") ?? ""),
    descripcion: String(formData.get("descripcion") ?? ""),
    orden: String(formData.get("orden") ?? ""),
    es_maxima_insignia: String(formData.get("es_maxima_insignia") ?? "false"),
    insignia_asset: String(formData.get("insignia_asset") ?? ""),
    basicos_requeridos: String(formData.get("basicos_requeridos") ?? "0"),
    opcionales_requeridos: String(formData.get("opcionales_requeridos") ?? "0"),
    personales_requeridos: String(formData.get("personales_requeridos") ?? "0"),
    indicadores_requeridos: String(
      formData.get("indicadores_requeridos") ?? "0",
    ),
  });

  if (!parsed.success) {
    return {
      error: "Revisa los campos marcados.",
      fieldErrors: catalogoFieldErrors(parsed.error),
    };
  }

  const supabase = await createClient();
  const { data, error } = await supabase
    .from("etapas")
    .insert({ rama, ...etapaPayload(parsed.data) })
    .select("id")
    .single();

  if (error || !data) {
    return { error: humanizeDbError(error?.message) };
  }

  await recordAudit({
    actor,
    accion: "etapa.crear",
    entidad: "etapas",
    entidadId: data.id,
    detalle: { rama, codigo: parsed.data.codigo, nombre: parsed.data.nombre },
  });

  revalidatePath("/catalogo");
  updateTag("catalogo");
  revalidatePath(`/catalogo/${rama}`);
  redirect(`${etapaHref(rama, data.id)}?creado=1`);
}

export async function updateEtapaAction(
  _prevState: CatalogoFormState,
  formData: FormData,
): Promise<CatalogoFormState> {
  const { profile: actor } = await requireAdmin();

  const parsed = updateEtapaSchema.safeParse({
    id: String(formData.get("id") ?? ""),
    codigo: String(formData.get("codigo") ?? ""),
    nombre: String(formData.get("nombre") ?? ""),
    descripcion: String(formData.get("descripcion") ?? ""),
    orden: String(formData.get("orden") ?? ""),
    es_maxima_insignia: String(formData.get("es_maxima_insignia") ?? "false"),
    insignia_asset: String(formData.get("insignia_asset") ?? ""),
    basicos_requeridos: String(formData.get("basicos_requeridos") ?? "0"),
    opcionales_requeridos: String(formData.get("opcionales_requeridos") ?? "0"),
    personales_requeridos: String(formData.get("personales_requeridos") ?? "0"),
    indicadores_requeridos: String(
      formData.get("indicadores_requeridos") ?? "0",
    ),
  });

  if (!parsed.success) {
    return {
      error: "Revisa los campos marcados.",
      fieldErrors: catalogoFieldErrors(parsed.error),
    };
  }

  const etapa = await getEtapaById(parsed.data.id);
  if (!etapa) {
    return { error: "La etapa no existe." };
  }
  if (!isRamaCatalogo(etapa.rama)) {
    return { error: "Esta rama no tiene catÃ¡logo." };
  }

  const supabase = await createClient();
  const { error } = await supabase
    .from("etapas")
    .update(etapaPayload(parsed.data))
    .eq("id", parsed.data.id);

  if (error) {
    return { error: humanizeDbError(error.message) };
  }

  await recordAudit({
    actor,
    accion: "etapa.actualizar",
    entidad: "etapas",
    entidadId: parsed.data.id,
    detalle: {
      rama: etapa.rama,
      antes: { nombre: etapa.nombre, orden: etapa.orden },
      despues: {
        nombre: parsed.data.nombre,
        orden: parsed.data.orden,
        es_maxima_insignia: parsed.data.es_maxima_insignia,
      },
    },
  });

  revalidatePath("/catalogo");
  updateTag("catalogo");
  revalidatePath(`/catalogo/${etapa.rama}`);
  revalidatePath(etapaHref(etapa.rama, etapa.id));
  return { error: null, success: "Etapa actualizada." };
}

export async function deleteEtapaAction(formData: FormData) {
  const { profile: actor } = await requireAdmin();
  const id = String(formData.get("id") ?? "");

  const etapa = id ? await getEtapaById(id) : null;
  if (!etapa || !isRamaCatalogo(etapa.rama)) {
    redirect("/catalogo?error=La%20etapa%20no%20existe.");
  }

  const evidencias = await countEvidenciasPorEtapa(etapa.id);
  if (evidencias > 0) {
    redirect(
      etapaErrorHref(
        etapa.rama,
        etapa.id,
        `No se puede eliminar: la etapa tiene ${evidencias} evidencia(s) asociada(s).`,
      ),
    );
  }

  const supabase = await createClient();
  const { error } = await supabase.from("etapas").delete().eq("id", etapa.id);

  if (error) {
    redirect(etapaErrorHref(etapa.rama, etapa.id, humanizeDbError(error.message)));
  }

  await recordAudit({
    actor,
    accion: "etapa.eliminar",
    entidad: "etapas",
    entidadId: etapa.id,
    detalle: { rama: etapa.rama, nombre: etapa.nombre },
  });

  revalidatePath("/catalogo");
  updateTag("catalogo");
  revalidatePath(`/catalogo/${etapa.rama}`);
  redirect(`/catalogo/${etapa.rama}?ok=1`);
}

export async function createPruebaAction(
  _prevState: CatalogoFormState,
  formData: FormData,
): Promise<CatalogoFormState> {
  const { profile: actor } = await requireAdmin();
  const etapaId = String(formData.get("etapa_id") ?? "");
  const rama = String(formData.get("rama") ?? "");

  if (!isRamaCatalogo(rama)) {
    return { error: "La rama del catÃ¡logo no es vÃ¡lida." };
  }

  const etapa = await getEtapaById(etapaId);
  if (!etapa || etapa.rama !== rama) {
    return { error: "La etapa no existe o no pertenece a esa rama." };
  }

  const parsed = pruebaSchema.safeParse({
    grupo: String(formData.get("grupo") ?? ""),
    nombre: String(formData.get("nombre") ?? ""),
    descripcion: String(formData.get("descripcion") ?? ""),
    tipo: String(formData.get("tipo") ?? "basico"),
    orden: String(formData.get("orden") ?? ""),
    grupo_orden: String(formData.get("grupo_orden") ?? ""),
    grupo_minimo: String(formData.get("grupo_minimo") ?? "0"),
  });

  if (!parsed.success) {
    return {
      error: "Revisa los campos marcados.",
      fieldErrors: catalogoFieldErrors(parsed.error),
    };
  }

  const supabase = await createClient();
  const { data, error } = await supabase
    .from("pruebas")
    .insert({ etapa_id: etapa.id, ...pruebaPayload(parsed.data) })
    .select("id")
    .single();

  if (error || !data) {
    return { error: humanizeDbError(error?.message) };
  }

  await recordAudit({
    actor,
    accion: "prueba.crear",
    entidad: "pruebas",
    entidadId: data.id,
    detalle: {
      rama,
      etapa_id: etapa.id,
      nombre: parsed.data.nombre,
      tipo: parsed.data.tipo,
    },
  });

  revalidatePath(`/catalogo/${rama}/${etapa.id}`);
  revalidatePath("/catalogo");
  updateTag("catalogo");
  redirect(`/catalogo/${rama}/${etapa.id}/${data.id}?creado=1`);
}

export async function updatePruebaAction(
  _prevState: CatalogoFormState,
  formData: FormData,
): Promise<CatalogoFormState> {
  const { profile: actor } = await requireAdmin();

  const parsed = updatePruebaSchema.safeParse({
    id: String(formData.get("id") ?? ""),
    grupo: String(formData.get("grupo") ?? ""),
    nombre: String(formData.get("nombre") ?? ""),
    descripcion: String(formData.get("descripcion") ?? ""),
    tipo: String(formData.get("tipo") ?? "basico"),
    orden: String(formData.get("orden") ?? ""),
    grupo_orden: String(formData.get("grupo_orden") ?? ""),
    grupo_minimo: String(formData.get("grupo_minimo") ?? "0"),
  });

  if (!parsed.success) {
    return {
      error: "Revisa los campos marcados.",
      fieldErrors: catalogoFieldErrors(parsed.error),
    };
  }

  const prueba = await getPruebaById(parsed.data.id);
  if (!prueba) {
    return { error: "La prueba no existe." };
  }

  const etapa = await getEtapaById(prueba.etapa_id);
  if (!etapa || !isRamaCatalogo(etapa.rama)) {
    return { error: "La etapa de la prueba no es vÃ¡lida." };
  }

  const supabase = await createClient();
  const { error } = await supabase
    .from("pruebas")
    .update(pruebaPayload(parsed.data))
    .eq("id", parsed.data.id);

  if (error) {
    return { error: humanizeDbError(error.message) };
  }

  await recordAudit({
    actor,
    accion: "prueba.actualizar",
    entidad: "pruebas",
    entidadId: parsed.data.id,
    detalle: {
      rama: etapa.rama,
      etapa_id: etapa.id,
      antes: { nombre: prueba.nombre, tipo: prueba.tipo, orden: prueba.orden },
      despues: {
        nombre: parsed.data.nombre,
        tipo: parsed.data.tipo,
        orden: parsed.data.orden,
      },
    },
  });

  revalidatePath(`/catalogo/${etapa.rama}/${etapa.id}`);
  revalidatePath(`/catalogo/${etapa.rama}/${etapa.id}/${prueba.id}`);
  return { error: null, success: "Prueba actualizada." };
}

export async function createIndicadorAction(
  _prevState: CatalogoFormState,
  formData: FormData,
): Promise<CatalogoFormState> {
  const { profile: actor } = await requireAdmin();
  const rama = String(formData.get("rama") ?? "");
  const contextoEtapaId = String(formData.get("etapa_id") ?? "");

  if (!isRamaCatalogo(rama)) {
    return { error: "La rama del catÃ¡logo no es vÃ¡lida." };
  }

  const parsed = indicadorSchema.safeParse({
    area: String(formData.get("area") ?? ""),
    area_orden: String(formData.get("area_orden") ?? ""),
    orden: String(formData.get("orden") ?? ""),
    descripcion: String(formData.get("descripcion") ?? ""),
  });

  if (!parsed.success) {
    return {
      error: "Revisa los campos marcados.",
      fieldErrors: catalogoFieldErrors(parsed.error),
    };
  }

  const supabase = await createClient();
  const { data, error } = await supabase
    .from("indicadores_logro")
    .insert({
      rama,
      area: parsed.data.area,
      area_orden: parsed.data.area_orden,
      orden: parsed.data.orden,
      descripcion: parsed.data.descripcion,
    })
    .select("id")
    .single();

  if (error || !data) {
    return { error: humanizeDbError(error?.message) };
  }

  await recordAudit({
    actor,
    accion: "indicador.crear",
    entidad: "indicadores_logro",
    entidadId: data.id,
    detalle: {
      rama,
      area: parsed.data.area,
      orden: parsed.data.orden,
    },
  });

  const contexto = contextoEtapaId ? await getEtapaById(contextoEtapaId) : null;
  const etapa = contexto && contexto.rama === rama ? contexto : null;
  revalidatePath("/catalogo");
  updateTag("catalogo");
  revalidatePath(`/catalogo/${rama}`);
  if (etapa) {
    revalidatePath(`/catalogo/${rama}/${etapa.id}`);
    redirect(`/catalogo/${rama}/${etapa.id}/indicadores/${data.id}?creado=1`);
  }
  redirect(`/catalogo/${rama}?ok=1`);
}

export async function updateIndicadorAction(
  _prevState: CatalogoFormState,
  formData: FormData,
): Promise<CatalogoFormState> {
  const { profile: actor } = await requireAdmin();

  const parsed = updateIndicadorSchema.safeParse({
    id: String(formData.get("id") ?? ""),
    area: String(formData.get("area") ?? ""),
    area_orden: String(formData.get("area_orden") ?? ""),
    orden: String(formData.get("orden") ?? ""),
    descripcion: String(formData.get("descripcion") ?? ""),
  });

  if (!parsed.success) {
    return {
      error: "Revisa los campos marcados.",
      fieldErrors: catalogoFieldErrors(parsed.error),
    };
  }

  const indicador = await getIndicadorById(parsed.data.id);
  if (!indicador || !isRamaCatalogo(indicador.rama)) {
    return { error: "El indicador no existe." };
  }

  const supabase = await createClient();
  const { error } = await supabase
    .from("indicadores_logro")
    .update({
      area: parsed.data.area,
      area_orden: parsed.data.area_orden,
      orden: parsed.data.orden,
      descripcion: parsed.data.descripcion,
    })
    .eq("id", parsed.data.id);

  if (error) {
    return { error: humanizeDbError(error.message) };
  }

  await recordAudit({
    actor,
    accion: "indicador.actualizar",
    entidad: "indicadores_logro",
    entidadId: parsed.data.id,
    detalle: {
      rama: indicador.rama,
      area: parsed.data.area,
      orden: parsed.data.orden,
    },
  });

  const contextoEtapaId = String(formData.get("etapa_id") ?? "");
  const contexto = contextoEtapaId ? await getEtapaById(contextoEtapaId) : null;
  revalidatePath("/catalogo");
  updateTag("catalogo");
  revalidatePath(`/catalogo/${indicador.rama}`);
  if (contexto && contexto.rama === indicador.rama) {
    revalidatePath(`/catalogo/${indicador.rama}/${contexto.id}`);
    revalidatePath(
      `/catalogo/${indicador.rama}/${contexto.id}/indicadores/${indicador.id}`,
    );
  }
  return { error: null, success: "Indicador actualizado." };
}

export async function deleteIndicadorAction(formData: FormData) {
  const { profile: actor } = await requireAdmin();
  const id = String(formData.get("id") ?? "");
  const indicador = id ? await getIndicadorById(id) : null;

  if (!indicador || !isRamaCatalogo(indicador.rama)) {
    redirect("/catalogo?error=El%20indicador%20no%20existe.");
  }

  const supabase = await createClient();
  const { count } = await supabase
    .from("logros_joven")
    .select("id", { count: "exact", head: true })
    .eq("indicador_id", indicador.id);

  if ((count ?? 0) > 0) {
    redirect(
      `/catalogo/${indicador.rama}?error=${encodeURIComponent(
        `No se puede eliminar: el indicador tiene ${count} logro(s) de jÃ³venes.`,
      )}`,
    );
  }

  const { error } = await supabase
    .from("indicadores_logro")
    .delete()
    .eq("id", indicador.id);

  if (error) {
    redirect(
      `/catalogo/${indicador.rama}?error=${encodeURIComponent(
        humanizeDbError(error.message),
      )}`,
    );
  }

  await recordAudit({
    actor,
    accion: "indicador.eliminar",
    entidad: "indicadores_logro",
    entidadId: indicador.id,
    detalle: {
      rama: indicador.rama,
      area: indicador.area,
      orden: indicador.orden,
    },
  });

  revalidatePath("/catalogo");
  updateTag("catalogo");
  revalidatePath(`/catalogo/${indicador.rama}`);
  redirect(`/catalogo/${indicador.rama}?ok=1`);
}

export async function deletePruebaAction(formData: FormData) {
  const { profile: actor } = await requireAdmin();
  const id = String(formData.get("id") ?? "");

  const prueba = id ? await getPruebaById(id) : null;
  if (!prueba) {
    redirect("/catalogo?error=La%20prueba%20no%20existe.");
  }

  const etapa = await getEtapaById(prueba.etapa_id);
  if (!etapa || !isRamaCatalogo(etapa.rama)) {
    redirect("/catalogo?error=La%20etapa%20de%20la%20prueba%20no%20es%20v%C3%A1lida.");
  }

  const evidencias = await countEvidenciasPorPrueba(prueba.id);
  if (evidencias > 0) {
    redirect(
      etapaErrorHref(
        etapa.rama,
        etapa.id,
        `No se puede eliminar: la prueba tiene ${evidencias} evidencia(s) asociada(s).`,
      ),
    );
  }

  const supabase = await createClient();
  const { error } = await supabase.from("pruebas").delete().eq("id", prueba.id);

  if (error) {
    redirect(etapaErrorHref(etapa.rama, etapa.id, humanizeDbError(error.message)));
  }

  await recordAudit({
    actor,
    accion: "prueba.eliminar",
    entidad: "pruebas",
    entidadId: prueba.id,
    detalle: {
      rama: etapa.rama,
      etapa_id: etapa.id,
      nombre: prueba.nombre,
    },
  });

  revalidatePath(`/catalogo/${etapa.rama}/${etapa.id}`);
  redirect(`${etapaHref(etapa.rama, etapa.id)}?ok=1`);
}
