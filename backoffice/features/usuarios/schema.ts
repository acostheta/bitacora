import { z } from "zod";

import { ROLES } from "@/lib/types";

const emailSchema = z
  .string()
  .trim()
  .toLowerCase()
  .max(160, "El email es demasiado largo.")
  .regex(/^[^@\s]+@[^@\s]+\.[^@\s]+$/, "Ingresa un email válido.");

const fechaSchema = z
  .string()
  .trim()
  .refine(
    (value) => value === "" || /^\d{4}-\d{2}-\d{2}$/.test(value),
    "Ingresa una fecha válida.",
  );

const baseUserSchema = z
  .object({
    nombres: z
      .string()
      .trim()
      .min(1, "Ingresa el nombre.")
      .max(80, "Máximo 80 caracteres."),
    apellidos: z.string().trim().max(80, "Máximo 80 caracteres."),
    email: emailSchema,
    fecha_nacimiento: fechaSchema,
    rol: z.enum(ROLES, { message: "Elige un rol válido." }),
    unidad_id: z.string().uuid("Elige una unidad."),
    subgrupo_id: z.union([z.string().uuid(), z.literal("")]),
    es_lider: z.enum(["true", "false"]).transform((value) => value === "true"),
    activo: z.enum(["true", "false"]).transform((value) => value === "true"),
  })
  .superRefine((value, ctx) => {
    if (value.rol === "joven") {
      if (value.subgrupo_id === "") {
        ctx.addIssue({
          code: "custom",
          path: ["subgrupo_id"],
          message: "El joven debe tener un pequeño equipo.",
        });
      }
      return;
    }

    if (value.subgrupo_id !== "") {
      ctx.addIssue({
        code: "custom",
        path: ["subgrupo_id"],
        message: "Solo los jóvenes tienen pequeño equipo.",
      });
    }

    if (value.es_lider) {
      ctx.addIssue({
        code: "custom",
        path: ["es_lider"],
        message: "Solo los jóvenes pueden ser líderes.",
      });
    }
  });

export const createUserSchema = baseUserSchema.extend({
  password: z
    .string()
    .min(8, "La contraseña debe tener al menos 8 caracteres.")
    .max(72, "La contraseña es demasiado larga."),
});

export const updateUserSchema = baseUserSchema.extend({
  id: z.string().uuid("Usuario inválido."),
});

export const adultUpdateSchema = z.object({
  id: z.string().uuid("Usuario inválido."),
  activo: z.enum(["true", "false"]).transform((value) => value === "true"),
  subgrupo_id: z.string().uuid("Elige un equipo."),
  es_lider: z.enum(["true", "false"]).transform((value) => value === "true"),
});

export const passwordSchema = z.object({
  id: z.string().uuid("Usuario inválido."),
  password: z
    .string()
    .min(8, "La contraseña debe tener al menos 8 caracteres.")
    .max(72, "La contraseña es demasiado larga."),
});

export type UserFormState = {
  error: string | null;
  success?: string | null;
  fieldErrors?: Record<string, string>;
};

export function fieldErrorsFrom(error: z.ZodError): Record<string, string> {
  const result: Record<string, string> = {};
  for (const issue of error.issues) {
    const key = String(issue.path[0] ?? "form");
    if (!result[key]) result[key] = issue.message;
  }
  return result;
}
