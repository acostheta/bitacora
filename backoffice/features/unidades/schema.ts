import { z } from "zod";

import { TIPOS_UNIDAD } from "@/lib/types";

export const unidadSchema = z.object({
  nombre: z
    .string()
    .trim()
    .min(1, "Ingresa el nombre de la unidad.")
    .max(80, "Máximo 80 caracteres."),
  tipo: z.enum(TIPOS_UNIDAD, { message: "Elige el tipo de unidad." }),
});

export const updateUnidadSchema = z.object({
  id: z.string().uuid("Unidad inválida."),
  nombre: z
    .string()
    .trim()
    .min(1, "Ingresa el nombre de la unidad.")
    .max(80, "Máximo 80 caracteres."),
});

export const equipoSchema = z.object({
  nombre: z
    .string()
    .trim()
    .min(1, "Ingresa el nombre del equipo.")
    .max(80, "Máximo 80 caracteres."),
});

export const updateEquipoSchema = equipoSchema.extend({
  id: z.string().uuid("Equipo inválido."),
});

export type UnidadFormState = {
  error: string | null;
  success?: string | null;
  fieldErrors?: Record<string, string>;
};

export function unidadFieldErrors(error: z.ZodError) {
  const result: Record<string, string> = {};
  for (const issue of error.issues) {
    const key = String(issue.path[0] ?? "form");
    if (!result[key]) result[key] = issue.message;
  }
  return result;
}
