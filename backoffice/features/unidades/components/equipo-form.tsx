"use client";

import { useActionState } from "react";

import {
  createEquipoAction,
  updateEquipoAction,
} from "@/features/unidades/actions";
import type { UnidadFormState } from "@/features/unidades/schema";
import { Alert } from "@/components/ui/alert";
import { Field } from "@/components/ui/label";
import { Input } from "@/components/ui/input";
import { SubmitButton } from "@/components/ui/submit-button";
import type { Subgrupo } from "@/lib/types";

export function EquipoForm({
  mode,
  unidadId,
  equipo,
}: {
  mode: "create" | "edit";
  unidadId: string;
  equipo?: Pick<Subgrupo, "id" | "nombre" | "es_sin_asignar">;
}) {
  const [state, formAction] = useActionState<UnidadFormState, FormData>(
    mode === "create" ? createEquipoAction : updateEquipoAction,
    { error: null },
  );

  return (
    <form action={formAction} className="space-y-3">
      <input type="hidden" name="unidad_id" value={unidadId} />
      {mode === "edit" && equipo ? (
        <input type="hidden" name="id" value={equipo.id} />
      ) : null}

      {state.error ? <Alert tone="error">{state.error}</Alert> : null}
      {state.success ? <Alert tone="success">{state.success}</Alert> : null}

      <div className="flex flex-col gap-2 sm:flex-row sm:items-end">
        <Field
          label={mode === "create" ? "Nuevo equipo" : "Nombre del equipo"}
          htmlFor={`equipo-${equipo?.id ?? "nuevo"}`}
          error={state.fieldErrors?.nombre}
          className="flex-1"
        >
          <Input
            id={`equipo-${equipo?.id ?? "nuevo"}`}
            name="nombre"
            defaultValue={equipo?.nombre ?? ""}
            required
            autoComplete="off"
            placeholder="Ej. Patrulla Halcón"
          />
        </Field>
        <SubmitButton variant={mode === "create" ? "primary" : "outline"}>
          {mode === "create" ? "Crear equipo" : "Guardar"}
        </SubmitButton>
      </div>
    </form>
  );
}
