import { z } from "zod";

const optionalText = (max: number) => z.string().trim().max(max);

const cantidad = z.coerce
  .number({ message: "Ingresa un número." })
  .int("Debe ser un número entero.")
  .min(0, "No puede ser negativo.");

export const etapaSchema = z.object({
  codigo: z
    .string()
    .trim()
    .min(1, "Ingresa el código.")
    .max(60, "Máximo 60 caracteres.")
    .regex(
      /^[a-z0-9_]+$/,
      "Usa solo minúsculas, números y guion bajo (sin espacios).",
    ),
  nombre: z
    .string()
    .trim()
    .min(1, "Ingresa el nombre.")
    .max(120, "Máximo 120 caracteres."),
  descripcion: optionalText(2000),
  orden: z.coerce
    .number({ message: "Ingresa el orden." })
    .int("Debe ser un número entero.")
    .min(1, "El orden empieza en 1."),
  es_maxima_insignia: z
    .enum(["true", "false"])
    .transform((value) => value === "true"),
  insignia_asset: optionalText(200),
  basicos_requeridos: cantidad.default(0),
  opcionales_requeridos: cantidad.default(0),
  personales_requeridos: cantidad.default(0),
  indicadores_requeridos: cantidad.default(0),
});

export const updateEtapaSchema = etapaSchema.extend({
  id: z.string().uuid("Etapa inválida."),
});

export const pruebaSchema = z.object({
  grupo: z
    .string()
    .trim()
    .min(1, "Ingresa el grupo.")
    .max(120, "Máximo 120 caracteres."),
  nombre: z
    .string()
    .trim()
    .min(1, "Ingresa el nombre.")
    .max(160, "Máximo 160 caracteres."),
  descripcion: z
    .string()
    .trim()
    .min(1, "Ingresa la descripción.")
    .max(4000, "Máximo 4000 caracteres."),
  tipo: z.enum(["basico", "opcional"], { message: "Elige el tipo." }),
  orden: z.coerce
    .number({ message: "Ingresa el orden." })
    .int("Debe ser un número entero.")
    .min(1, "El orden empieza en 1."),
  grupo_orden: z.coerce
    .number({ message: "Ingresa el orden del grupo." })
    .int("Debe ser un número entero.")
    .min(1, "El orden del grupo empieza en 1."),
  grupo_minimo: cantidad.default(0),
});

export const updatePruebaSchema = pruebaSchema.extend({
  id: z.string().uuid("Prueba inválida."),
});

const ordenPositivo = z.coerce
  .number({ message: "Ingresa un número." })
  .int("Debe ser un número entero.")
  .min(1, "El orden empieza en 1.");

export const indicadorSchema = z.object({
  area: z
    .string()
    .trim()
    .min(1, "Ingresa el área.")
    .max(80, "Máximo 80 caracteres."),
  area_orden: ordenPositivo,
  orden: ordenPositivo,
  descripcion: z
    .string()
    .trim()
    .min(1, "Ingresa la descripción.")
    .max(2000, "Máximo 2000 caracteres."),
});

export const updateIndicadorSchema = indicadorSchema.extend({
  id: z.string().uuid("Indicador inválido."),
});

export type CatalogoFormState = {
  error: string | null;
  success?: string | null;
  fieldErrors?: Record<string, string>;
};

export function catalogoFieldErrors(error: z.ZodError) {
  const result: Record<string, string> = {};
  for (const issue of error.issues) {
    const key = String(issue.path[0] ?? "form");
    if (!result[key]) result[key] = issue.message;
  }
  return result;
}
