import "server-only";

import { createClient } from "@/lib/supabase/server";
import {
  RAMA_LABEL,
  ROL_LABEL,
  TIPO_PRUEBA_LABEL,
  liderLabel,
  type Profile,
} from "@/lib/types";
import type { CsvRow } from "@/features/reportes/csv";
import type { ProgresoJoven } from "@/features/progreso/queries";
import type { LogrosJoven } from "@/features/logros/queries";

const PROFILE_SELECT =
  "id, nombres, apellidos, email, rol, rama, unidad_id, subgrupo_id, es_lider, activo, created_at, unidad:unidades(id, nombre, tipo, es_staff), subgrupo:subgrupos(id, nombre)";

export async function getUsuariosReporte(
  viewer: Pick<Profile, "rol" | "unidad_id" | "subgrupo_id" | "es_lider">,
): Promise<CsvRow[]> {
  const supabase = await createClient();
  let query = supabase
    .from("profiles")
    .select(PROFILE_SELECT)
    .order("rol")
    .order("nombres");

  if (viewer.rol === "adulto") {
    query = query.eq("rol", "joven").eq("unidad_id", viewer.unidad_id);
  } else if (viewer.rol === "joven") {
    query = query
      .eq("rol", "joven")
      .eq("subgrupo_id", viewer.subgrupo_id ?? "");
  } else if (viewer.rol !== "admin") {
    return [];
  }

  const { data, error } = await query;
  if (error) throw new Error(error.message);

  const rows: CsvRow[] = [
    [
      "nombres",
      "apellidos",
      "email",
      "rol",
      "unidad",
      "equipo",
      "liderazgo",
      "estado",
      "fecha_alta",
    ],
  ];

  for (const profile of (data ?? []) as unknown as Profile[]) {
    rows.push([
      profile.nombres,
      profile.apellidos,
      profile.email,
      ROL_LABEL[profile.rol],
      profile.unidad?.es_staff ? "Staff" : (profile.unidad?.nombre ?? ""),
      profile.subgrupo?.nombre ?? "",
      profile.rol === "joven" && profile.es_lider
        ? liderLabel(profile.unidad?.tipo)
        : "",
      profile.activo ? "Activo" : "Inactivo",
      profile.created_at.slice(0, 10),
    ]);
  }

  return rows;
}

const FICHA_HEADER: CsvRow = [
  "seccion",
  "rama",
  "etapa",
  "etapa_orden",
  "grupo_area",
  "item",
  "tipo",
  "estado",
  "evidencias",
  "avance_porcentaje",
];

export function filasFicha(
  data: ProgresoJoven,
  logros: LogrosJoven,
): CsvRow[] {
  const rows: CsvRow[] = [FICHA_HEADER];

  if (data.tipo === "estandar") {
    for (const etapa of data.etapas) {
      const avance = Math.round(etapa.porcentaje * 100);
      for (const grupo of etapa.grupos) {
        for (const prueba of grupo.pruebas) {
          rows.push([
            "Adelanto",
            RAMA_LABEL[etapa.etapa.rama],
            etapa.etapa.nombre,
            etapa.etapa.orden,
            grupo.nombre,
            prueba.nombre,
            TIPO_PRUEBA_LABEL[prueba.tipo],
            prueba.completada ? "Cumplida" : "Pendiente",
            prueba.evidencias,
            avance,
          ]);
        }
      }
    }
  }

  if (data.tipo === "clan") {
    for (const etapa of data.etapas) {
      const avance = Math.round(etapa.porcentaje * 100);
      const cuotas: [string, number, number][] = [
        ["Básicas", etapa.basicosCompletados, etapa.basicosRequeridos],
        ["Opcionales", etapa.opcionalesCompletados, etapa.opcionalesRequeridos],
        ["Personales", etapa.personalesCompletadas.length, etapa.personalesRequeridos],
      ];

      for (const [nombre, completadas, requeridas] of cuotas) {
        if (requeridas === 0 && completadas === 0) continue;
        rows.push([
          "Cuota Clan",
          RAMA_LABEL[etapa.etapa.rama],
          etapa.etapa.nombre,
          etapa.etapa.orden,
          "Cuota",
          nombre,
          "",
          completadas >= requeridas ? "Cumplida" : "Pendiente",
          "",
          avance,
        ]);
      }

      for (const actividad of etapa.actividadesCompletadas) {
        rows.push([
          "Actividad Clan",
          RAMA_LABEL[etapa.etapa.rama],
          etapa.etapa.nombre,
          etapa.etapa.orden,
          `${actividad.area} / ${actividad.subarea}`,
          actividad.nombre,
          TIPO_PRUEBA_LABEL[actividad.tipo],
          "Cumplida",
          "",
          avance,
        ]);
      }

      for (const personal of etapa.personalesCompletadas) {
        rows.push([
          "Actividad personal",
          RAMA_LABEL[etapa.etapa.rama],
          etapa.etapa.nombre,
          etapa.etapa.orden,
          "Personal",
          personal.nombre,
          "Personal",
          "Cumplida",
          "",
          avance,
        ]);
      }
    }
  }

  for (const etapa of logros.etapas) {
    for (const area of etapa.areas) {
      for (const indicador of area.indicadores) {
        rows.push([
          "Logro",
          RAMA_LABEL[etapa.etapa.rama],
          etapa.etapa.nombre,
          etapa.etapa.orden,
          area.area,
          indicador.descripcion,
          "",
          area.completados.has(indicador.id) ? "Logrado" : "Pendiente",
          "",
          Math.round(area.porcentaje * 100),
        ]);
      }
    }
  }

  return rows;
}
