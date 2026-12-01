import { z } from "zod";

import { RAMAS, ROLES } from "@/lib/types";

const emailSchema = z
  .string()
  .trim()
  .toLowerCase()
  .max(160, "El email es demasiado largo.")
  .regex(/^[^@\s]+@[^@\s]+\.[^@\s]+$/, "Ingresá un email válido.");

const fechaSchema = z
  .string()
  .trim()
  .refine(
    (value) => value === "" || /^\d{4}-\d{2}-\d{2}$/.test(value),
    "Ingresá una fecha válida.",
  );

const baseUserSchema = z
  .object({
    nombres: z
      .string()
      .trim()
      .min(1, "Ingresá el nombre.")
      .max(80, "Máximo 80 caracteres."),
    apellidos: z.string().trim().max(80, "Máximo 80 caracteres."),
    email: emailSchema,
    fecha_nacimiento: fechaSchema,
    rol: z.enum(ROLES, { message: "Elegí un rol válido." }),
    rama: z.union([z.enum(RAMAS), z.literal("")]),
    subgrupo_id: z.union([z.string().uuid(), z.literal("")]),
    activo: z.enum(["true", "false"]).transform((value) => value === "true"),
  })
  .superRefine((value, ctx) => {
    if (value.rol === "admin") {
      if (value.rama !== "") {
        ctx.addIssue({
          code: "custom",
          path: ["rama"],
          message: "El administrador no tiene rama.",
        });
      }
      if (value.subgrupo_id !== "") {
        ctx.addIssue({
          code: "custom",
          path: ["subgrupo_id"],
          message: "El administrador no tiene subgrupo.",
        });
      }
      return;
    }

    if (value.rol === "adulto") {
      if (value.rama === "") {
        ctx.addIssue({
          code: "custom",
          path: ["rama"],
          message: "Elegí la rama del adulto.",
        });
      }
      if (value.subgrupo_id !== "") {
        ctx.addIssue({
          code: "custom",
          path: ["subgrupo_id"],
          message: "El adulto no tiene subgrupo.",
        });
      }
      return;
    }

    if (value.subgrupo_id !== "" && value.rama !== "tropa" && value.rama !== "comunidad") {
      ctx.addIssue({
        code: "custom",
        path: ["subgrupo_id"],
        message: "Solo Tropa y Comunidad admiten subgrupo.",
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
  subgrupo_id: z.union([z.string().uuid(), z.literal("")]),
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
