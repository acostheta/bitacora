import { z } from "zod";

import { DIAS_SEMANA, TIPOS_UNIDAD } from "@/lib/types";

const horaReunion = z
  .string()
  .trim()
  .refine(
    (value) => value === "" || /^([01]\d|2[0-3]):[0-5]\d$/.test(value),
    "Usa una hora válida (HH:MM).",
  );

const datosReunion = {
  lugar_reunion: z
    .string()
    .trim()
    .max(120, "Máximo 120 caracteres."),
  hora_reunion: horaReunion,
  dia_reunion: z.enum(DIAS_SEMANA, { message: "Elige un día de reunión." }),
};

export const unidadSchema = z.object({
  tipo: z.enum(TIPOS_UNIDAD, { message: "Elige la unidad." }),
  nombre: z
    .string()
    .trim()
    .min(1, "Ingresa el nombre de la unidad.")
    .max(80, "Máximo 80 caracteres."),
  ...datosReunion,
});

export const updateUnidadSchema = z.object({
  id: z.string().uuid("Unidad inválida."),
  nombre: z
    .string()
    .trim()
    .min(1, "Ingresa el nombre de la unidad.")
    .max(80, "Máximo 80 caracteres."),
  ...datosReunion,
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
