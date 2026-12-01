import { z } from "zod";

const optionalText = (max: number) => z.string().trim().max(max);

const cantidad = z.coerce
  .number({ message: "Ingresá un número." })
  .int("Debe ser un número entero.")
  .min(0, "No puede ser negativo.");

export const etapaSchema = z.object({
  codigo: z
    .string()
    .trim()
    .min(1, "Ingresá el código.")
    .max(60, "Máximo 60 caracteres.")
    .regex(
      /^[a-z0-9_]+$/,
      "Usá solo minúsculas, números y guion bajo (sin espacios).",
    ),
  nombre: z
    .string()
    .trim()
    .min(1, "Ingresá el nombre.")
    .max(120, "Máximo 120 caracteres."),
  descripcion: optionalText(2000),
  orden: z.coerce
    .number({ message: "Ingresá el orden." })
    .int("Debe ser un número entero.")
    .min(1, "El orden empieza en 1."),
  es_maxima_insignia: z
    .enum(["true", "false"])
    .transform((value) => value === "true"),
  insignia_asset: optionalText(200),
  basicos_requeridos: cantidad.default(0),
  opcionales_requeridos: cantidad.default(0),
  personales_requeridos: cantidad.default(0),
});

export const updateEtapaSchema = etapaSchema.extend({
  id: z.string().uuid("Etapa inválida."),
});

export const pruebaSchema = z.object({
  grupo: z
    .string()
    .trim()
    .min(1, "Ingresá el grupo.")
    .max(120, "Máximo 120 caracteres."),
  nombre: z
    .string()
    .trim()
    .min(1, "Ingresá el nombre.")
    .max(160, "Máximo 160 caracteres."),
  descripcion: z
    .string()
    .trim()
    .min(1, "Ingresá la descripción.")
    .max(4000, "Máximo 4000 caracteres."),
  tipo: z.enum(["basico", "opcional"], { message: "Elegí el tipo." }),
  orden: z.coerce
    .number({ message: "Ingresá el orden." })
    .int("Debe ser un número entero.")
    .min(1, "El orden empieza en 1."),
  grupo_orden: z.coerce
    .number({ message: "Ingresá el orden del grupo." })
    .int("Debe ser un número entero.")
    .min(1, "El orden del grupo empieza en 1."),
  grupo_minimo: cantidad.default(0),
});

export const updatePruebaSchema = pruebaSchema.extend({
  id: z.string().uuid("Prueba inválida."),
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
