import { z } from "zod";

export const subgrupoRamaSchema = z.enum(["tropa", "comunidad"], {
  message: "Elegí Tropa o Comunidad.",
});

export const subgrupoSchema = z.object({
  nombre: z
    .string()
    .trim()
    .min(1, "Ingresá el nombre.")
    .max(80, "Máximo 80 caracteres."),
  rama: subgrupoRamaSchema,
});

export const updateSubgrupoSchema = subgrupoSchema.extend({
  id: z.string().uuid("Subgrupo inválido."),
});

export type SubgrupoFormState = {
  error: string | null;
  success?: string | null;
  fieldErrors?: Record<string, string>;
};

export function subgrupoFieldErrors(error: z.ZodError) {
  const result: Record<string, string> = {};
  for (const issue of error.issues) {
    const key = String(issue.path[0] ?? "form");
    if (!result[key]) result[key] = issue.message;
  }
  return result;
}

export function tipoForRama(rama: "tropa" | "comunidad") {
  return rama === "tropa" ? "patrulla" : "equipo";
}
