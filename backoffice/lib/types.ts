export const ROLES = ["admin", "adulto", "joven"] as const;
export type Rol = (typeof ROLES)[number];

export const RAMAS = ["manada", "tropa", "comunidad", "clan"] as const;
export type Rama = (typeof RAMAS)[number];

export const RAMAS_CATALOGO = ["manada", "tropa", "clan"] as const;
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

export type Subgrupo = {
  id: string;
  nombre: string;
  tipo: TipoSubgrupo;
  rama: Rama;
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
  subgrupo_id: string | null;
  activo: boolean;
  created_at: string;
  updated_at: string;
  subgrupo?: Pick<Subgrupo, "id" | "nombre" | "tipo" | "rama"> | null;
};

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
    nombres: string;
    apellidos: string;
    rama: Rama | null;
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
