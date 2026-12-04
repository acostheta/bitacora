import "server-only";

import { createClient } from "@/lib/supabase/server";
import type {
  ClanActividad,
  Etapa,
  Prueba,
  Profile,
} from "@/lib/types";
import {
  calcularProgresoClan,
  calcularProgresoEstandar,
  resumenClan,
  resumenEstandar,
  type EvidenciaResumen,
  type ProgresoEtapaClan,
  type ProgresoEtapaEstandar,
  type ResumenProgreso,
} from "@/features/progreso/domain";

export type EvidenciaDetalle = EvidenciaResumen & {
  media_path: string;
  descripcion: string;
  created_at: string;
};

export type ProgresoJoven =
  | {
      tipo: "sin-catalogo";
      joven: Profile;
      etapas: [];
      resumen: null;
      evidencias: EvidenciaDetalle[];
    }
  | {
      tipo: "estandar";
      joven: Profile;
      etapas: ProgresoEtapaEstandar[];
      resumen: ResumenProgreso;
      evidencias: EvidenciaDetalle[];
    }
  | {
      tipo: "clan";
      joven: Profile;
      etapas: ProgresoEtapaClan[];
      resumen: ResumenProgreso;
      evidencias: EvidenciaDetalle[];
    };

const PROFILE_SELECT =
  "id, nombres, apellidos, email, fecha_nacimiento, avatar_url, rol, rama, unidad_id, subgrupo_id, es_lider, activo, created_at, updated_at, unidad:unidades(id, nombre, tipo, es_staff), subgrupo:subgrupos(id, nombre, tipo, rama, unidad_id, es_sin_asignar)";

const EVIDENCIA_SELECT =
  "id, prueba_id, clan_etapa_id, clan_actividad_id, clan_personal_id, media_tipo, media_path, descripcion, created_at";

export async function getProgresoJoven(
  jovenId: string,
): Promise<ProgresoJoven | null> {
  const supabase = await createClient();

  const { data: profileData, error: profileError } = await supabase
    .from("profiles")
    .select(PROFILE_SELECT)
    .eq("id", jovenId)
    .maybeSingle();

  if (profileError) throw new Error(profileError.message);

  const joven = (profileData as unknown as Profile | null) ?? null;
  if (!joven) return null;

  const rama = joven.rama;
  if (
    joven.rol !== "joven" ||
    !rama ||
    rama === "comunidad"
  ) {
    return {
      tipo: "sin-catalogo",
      joven,
      etapas: [],
      resumen: null,
      evidencias: [],
    };
  }

  const { data: etapasData, error: etapasError } = await supabase
    .from("etapas")
    .select(
      "id, rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset, basicos_requeridos, opcionales_requeridos, personales_requeridos, created_at, updated_at",
    )
    .eq("rama", rama)
    .order("orden");

  if (etapasError) throw new Error(etapasError.message);
  const etapas = (etapasData ?? []) as Etapa[];

  const { data: propiasData, error: propiasError } = await supabase
    .from("evidencias")
    .select(EVIDENCIA_SELECT)
    .eq("joven_id", jovenId)
    .order("created_at", { ascending: false });

  if (propiasError) throw new Error(propiasError.message);
  const propias = (propiasData ?? []) as unknown as EvidenciaDetalle[];

  const { data: etiquetasData, error: etiquetasError } = await supabase
    .from("evidencia_participantes")
    .select("evidencia_id")
    .eq("joven_id", jovenId);

  if (etiquetasError) throw new Error(etiquetasError.message);
  const idsCompartidas = (etiquetasData ?? [])
    .map((item) => item.evidencia_id as string)
    .filter(Boolean);

  let compartidas: EvidenciaDetalle[] = [];
  if (idsCompartidas.length > 0) {
    const { data: compartidasData, error: compartidasError } = await supabase
      .from("evidencias")
      .select(EVIDENCIA_SELECT)
      .in("id", idsCompartidas)
      .is("clan_personal_id", null)
      .order("created_at", { ascending: false });

    if (compartidasError) throw new Error(compartidasError.message);
    compartidas = (compartidasData ?? []) as unknown as EvidenciaDetalle[];
  }

  const evidenciasPorId = new Map<string, EvidenciaDetalle>();
  for (const evidencia of propias) evidenciasPorId.set(evidencia.id, evidencia);
  for (const evidencia of compartidas) {
    evidenciasPorId.set(evidencia.id, evidencia);
  }
  const evidencias = Array.from(evidenciasPorId.values()).sort((a, b) =>
    b.created_at.localeCompare(a.created_at),
  );

  if (rama === "clan") {
    const [{ data: actividadesData, error: actividadesError }, { data: personalesData, error: personalesError }] =
      await Promise.all([
        supabase
          .from("clan_actividades")
          .select(
            "id, area, area_orden, subarea, subarea_orden, nombre, descripcion, tipo, orden",
          )
          .order("area_orden")
          .order("subarea_orden")
          .order("orden"),
        supabase
          .from("clan_actividades_personales")
          .select("id, etapa_id, nombre")
          .eq("joven_id", jovenId)
          .order("nombre"),
      ]);

    if (actividadesError) throw new Error(actividadesError.message);
    if (personalesError) throw new Error(personalesError.message);

    const etapasClan = calcularProgresoClan(
      etapas,
      (actividadesData ?? []) as ClanActividad[],
      (personalesData ?? []) as { id: string; etapa_id: string; nombre: string }[],
      evidencias,
    );

    return {
      tipo: "clan",
      joven,
      etapas: etapasClan,
      resumen: resumenClan(etapasClan, evidencias),
      evidencias,
    };
  }

  let pruebas: Prueba[] = [];
  if (etapas.length > 0) {
    const { data: pruebasData, error: pruebasError } = await supabase
      .from("pruebas")
      .select(
        "id, etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo, created_at, updated_at",
      )
      .in(
        "etapa_id",
        etapas.map((etapa) => etapa.id),
      )
      .order("grupo_orden")
      .order("orden");

    if (pruebasError) throw new Error(pruebasError.message);
    pruebas = (pruebasData ?? []) as Prueba[];
  }

  const etapasEstandar = calcularProgresoEstandar(etapas, pruebas, evidencias);

  return {
    tipo: "estandar",
    joven,
    etapas: etapasEstandar,
    resumen: resumenEstandar(etapasEstandar, evidencias),
    evidencias,
  };
}
