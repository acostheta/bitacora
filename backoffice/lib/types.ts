export const ROLES = ["admin", "adulto", "joven"] as const;
export type Rol = (typeof ROLES)[number];

export const RAMAS = ["manada", "tropa", "comunidad", "clan"] as const;
export type Rama = (typeof RAMAS)[number];

export const DIAS_SEMANA = [
  "lunes",
  "martes",
  "miercoles",
  "jueves",
  "viernes",
  "sabado",
  "domingo",
] as const;
export type DiaSemana = (typeof DIAS_SEMANA)[number];

export const DIA_SEMANA_LABEL: Record<DiaSemana, string> = {
  lunes: "Lunes",
  martes: "Martes",
  miercoles: "Miércoles",
  jueves: "Jueves",
  viernes: "Viernes",
  sabado: "Sábado",
  domingo: "Domingo",
};

export const RAMAS_CATALOGO = [
  "manada",
  "tropa",
  "comunidad",
  "clan",
] as const;
export type RamaCatalogo = (typeof RAMAS_CATALOGO)[number];

export const TIPOS_SUBGRUPO = ["patrulla", "equipo"] as const;
export type TipoSubgrupo = (typeof TIPOS_SUBGRUPO)[number];

export const TIPOS_PRUEBA = ["basico", "opcional"] as const;
export type TipoPrueba = (typeof TIPOS_PRUEBA)[number];

export const TIPOS_MEDIA = ["foto", "video"] as const;
export type TipoMedia = (typeof TIPOS_MEDIA)[number];

export const ROL_LABEL: Record<Rol, string> = {
  admin: "Administrador",
  adulto: "Adulto",
  joven: "Joven",
};

export const RAMA_LABEL: Record<Rama, string> = {
  manada: "Manada",
  tropa: "Tropa",
  comunidad: "Comunidad",
  clan: "Clan",
};

export const TIPO_SUBGRUPO_LABEL: Record<TipoSubgrupo, string> = {
  patrulla: "Patrulla",
  equipo: "Equipo",
};

export const TIPO_PRUEBA_LABEL: Record<TipoPrueba, string> = {
  basico: "Básica",
  opcional: "Opcional",
};

export const TIPO_MEDIA_LABEL: Record<TipoMedia, string> = {
  foto: "Foto",
  video: "Video",
};

export type Unidad = {
  id: string;
  nombre: string;
  tipo: Rama | null;
  es_staff: boolean;
  lugar_reunion?: string | null;
  hora_reunion?: string | null;
  dia_reunion?: DiaSemana;
  created_at: string;
  updated_at: string;
};

export type Subgrupo = {
  id: string;
  nombre: string;
  tipo: TipoSubgrupo;
  rama: Rama | null;
  unidad_id: string;
  es_sin_asignar: boolean;
  created_at: string;
  updated_at: string;
};

export type Profile = {
  id: string;
  nombres: string;
  apellidos: string;
  email: string;
  fecha_nacimiento: string | null;
  avatar_url: string | null;
  rol: Rol;
  rama: Rama | null;
  unidad_id: string;
  subgrupo_id: string | null;
  es_lider: boolean;
  activo: boolean;
  created_at: string;
  updated_at: string;
  unidad?: Pick<Unidad, "id" | "nombre" | "tipo" | "es_staff"> | null;
  subgrupo?: Pick<
    Subgrupo,
    "id" | "nombre" | "tipo" | "rama" | "unidad_id" | "es_sin_asignar"
  > | null;
};

export function puedeSerLider(rama: Rama | null | undefined) {
  return rama === "tropa" || rama === "comunidad";
}

export function liderLabel(rama: Rama | null | undefined) {
  if (rama === "tropa") return "Guía";
  if (rama === "comunidad") return "Coordinador";
  return "Líder";
}

export function nombreVisibleUnidad(unidad: {
  nombre: string;
  tipo?: Rama | null;
  es_staff: boolean;
}) {
  const nombre = unidad.nombre.trim();

  if (unidad.es_staff) {
    const base = nombre.toLowerCase();
    if (base === "staff" || base === "soporte") return "Soporte";
    if (base.startsWith("soporte ")) return `Soporte${nombre.slice(7)}`;
    if (base.startsWith("staff ")) return `Soporte${nombre.slice(5)}`;
    return `Soporte ${nombre}`;
  }

  if (!unidad.tipo) return nombre;

  const tipo = TIPO_UNIDAD_LABEL[unidad.tipo];
  const base = nombre.toLowerCase();
  const prefijo = tipo.toLowerCase();

  if (base === prefijo) return tipo;
  if (base.startsWith(`${prefijo} `)) {
    return `${tipo}${nombre.slice(prefijo.length)}`;
  }

  return `${tipo} ${nombre}`;
}

export function unidadLabel(
  unidad: {
    nombre: string;
    tipo?: Rama | null;
    es_staff: boolean;
  } | null | undefined,
) {
  if (!unidad) return "Sin unidad";
  return nombreVisibleUnidad(unidad);
}

export const TIPOS_UNIDAD = [...RAMAS, "soporte"] as const;
export type TipoUnidad = (typeof TIPOS_UNIDAD)[number];

export const TIPO_UNIDAD_LABEL: Record<TipoUnidad, string> = {
  manada: "Manada",
  tropa: "Tropa",
  comunidad: "Comunidad",
  clan: "Clan",
  soporte: "Soporte",
};

export const CAPACIDAD_JOVENES: Record<Rama, number> = {
  manada: 24,
  tropa: 32,
  comunidad: 24,
  clan: 12,
};

export function tipoUnidad(unidad: {
  tipo: Rama | null;
  es_staff: boolean;
}): TipoUnidad {
  return unidad.es_staff || !unidad.tipo ? "soporte" : unidad.tipo;
}

export function capacidadUnidad(tipo: TipoUnidad): number | null {
  return tipo === "soporte" ? null : CAPACIDAD_JOVENES[tipo];
}

export function porcentajeMembresia(
  jovenes: number,
  tipo: TipoUnidad,
): number | null {
  const capacidad = capacidadUnidad(tipo);
  if (!capacidad) return null;
  return Math.min(100, Math.round((jovenes / capacidad) * 100));
}

export type Etapa = {
  id: string;
  rama: Rama;
  codigo: string;
  nombre: string;
  descripcion: string | null;
  orden: number;
  es_maxima_insignia: boolean;
  insignia_asset: string | null;
  basicos_requeridos?: number;
  opcionales_requeridos?: number;
  personales_requeridos?: number;
  indicadores_requeridos?: number;
  created_at: string;
  updated_at: string;
  pruebas?: { count: number }[];
};

export type Prueba = {
  id: string;
  etapa_id: string;
  grupo: string;
  nombre: string;
  descripcion: string;
  tipo: TipoPrueba;
  orden: number;
  grupo_orden: number;
  grupo_minimo: number;
  created_at: string;
  updated_at: string;
};

export type IndicadorLogro = {
  id: string;
  rama: Rama;
  area: string;
  area_orden: number;
  orden: number;
  descripcion: string;
  created_at: string;
  updated_at: string;
};

export type LogroIndicadorJoven = {
  id: string;
  joven_id: string;
  indicador_id: string;
  etapa_id: string;
  fecha_meta: string | null;
  fecha_real: string | null;
  nota: string | null;
};

export type ClanActividad = {
  id: string;
  area: string;
  area_orden: number;
  subarea: string;
  subarea_orden: number;
  nombre: string;
  descripcion: string;
  tipo: TipoPrueba;
  orden: number;
};

export type Evidencia = {
  id: string;
  joven_id: string;
  prueba_id: string | null;
  clan_etapa_id: string | null;
  clan_actividad_id: string | null;
  clan_personal_id: string | null;
  media_path: string;
  media_tipo: TipoMedia;
  descripcion: string;
  created_at: string;
  updated_at: string;
  joven?: {
    id: string;
    nombres: string;
    apellidos: string;
    rama: Rama | null;
    unidad_id: string;
    subgrupo_id: string | null;
    es_lider: boolean;
    unidad?: { nombre: string; es_staff: boolean } | null;
    equipo?: { nombre: string } | null;
  } | null;
  prueba?: {
    nombre: string;
    etapa?: { nombre: string; rama: Rama } | null;
  } | null;
  clan_etapa?: { nombre: string; rama: Rama } | null;
  clan_actividad?: {
    nombre: string;
    area: string;
    subarea: string;
  } | null;
  clan_personal?: { nombre: string } | null;
};

export type AuditEntry = {
  id: string;
  actor_id: string | null;
  actor_email: string | null;
  accion: string;
  entidad: string;
  entidad_id: string | null;
  detalle: Record<string, unknown>;
  created_at: string;
};

export const CATALOGO_POR_RAMA: Record<
  RamaCatalogo,
  { nombre: string; descripcion: string }
> = {
  manada: {
    nombre: "Manada",
    descripcion: "Seis etapas y 100 pruebas del Adelanto Básico.",
  },
  tropa: {
    nombre: "Tropa",
    descripcion: "Cuatro etapas y 117 pruebas, incluida Scout de Bolívar.",
  },
  comunidad: {
    nombre: "Comunidad",
    descripcion: "Cuatro etapas con indicadores de logro.",
  },
  clan: {
    nombre: "Clan",
    descripcion: "Cinco etapas con cuotas y 204 actividades compartidas.",
  },
};

export function isRamaCatalogo(value: string): value is RamaCatalogo {
  return (RAMAS_CATALOGO as readonly string[]).includes(value);
}

export function isRol(value: string): value is Rol {
  return (ROLES as readonly string[]).includes(value);
}

export function isRama(value: string): value is Rama {
  return (RAMAS as readonly string[]).includes(value);
}
