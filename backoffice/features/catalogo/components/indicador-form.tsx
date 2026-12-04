"use client";

import Link from "next/link";
import { useActionState } from "react";

import {
  createIndicadorAction,
  updateIndicadorAction,
} from "@/features/catalogo/actions";
import type { CatalogoFormState } from "@/features/catalogo/schema";
import { Alert } from "@/components/ui/alert";
import { buttonClasses } from "@/components/ui/button";
import { Field } from "@/components/ui/label";
import { Input } from "@/components/ui/input";
import { SubmitButton } from "@/components/ui/submit-button";
import { Textarea } from "@/components/ui/textarea";
import type { IndicadorLogro, RamaCatalogo } from "@/lib/types";

export function IndicadorForm({
  mode,
  rama,
  etapaId,
  indicador,
  nextOrden,
  nextAreaOrden,
}: {
  mode: "create" | "edit";
  rama: RamaCatalogo;
  etapaId: string;
  indicador?: IndicadorLogro;
  nextOrden: number;
  nextAreaOrden: number;
}) {
  const [state, formAction] = useActionState<CatalogoFormState, FormData>(
    mode === "create" ? createIndicadorAction : updateIndicadorAction,
    { error: null },
  );

  return (
    <form action={formAction} className="space-y-4">
      <input type="hidden" name="etapa_id" value={etapaId} />
      <input type="hidden" name="rama" value={rama} />
      {mode === "edit" && indicador ? (
        <input type="hidden" name="id" value={indicador.id} />
      ) : null}

      {state.error ? <Alert tone="error">{state.error}</Alert> : null}
      {state.success ? <Alert tone="success">{state.success}</Alert> : null}

      <div className="grid gap-4 sm:grid-cols-3">
        <Field
          label="Área"
          htmlFor="area"
          error={state.fieldErrors?.area}
          hint="Ej. Corporalidad"
        >
          <Input
            id="area"
            name="area"
            defaultValue={indicador?.area ?? ""}
            required
            autoComplete="off"
          />
        </Field>

        <Field
          label="Orden del área"
          htmlFor="area_orden"
          error={state.fieldErrors?.area_orden}
        >
          <Input
            id="area_orden"
            name="area_orden"
            type="number"
            min={1}
            defaultValue={indicador?.area_orden ?? nextAreaOrden}
            required
          />
        </Field>

        <Field
          label="Orden del indicador"
          htmlFor="orden"
          error={state.fieldErrors?.orden}
        >
          <Input
            id="orden"
            name="orden"
            type="number"
            min={1}
            defaultValue={indicador?.orden ?? nextOrden}
            required
          />
        </Field>
      </div>

      <Field
        label="Descripción"
        htmlFor="descripcion"
        error={state.fieldErrors?.descripcion}
      >
        <Textarea
          id="descripcion"
          name="descripcion"
          defaultValue={indicador?.descripcion ?? ""}
          rows={4}
          required
        />
      </Field>

      <div className="flex items-center justify-end gap-2 border-t border-border pt-4">
        <Link
          href={
            mode === "edit" && indicador
              ? `/catalogo/${rama}/${etapaId}/indicadores/${indicador.id}`
              : `/catalogo/${rama}/${etapaId}`
          }
          className={buttonClasses({ variant: "ghost" })}
        >
          Cancelar
        </Link>
        <SubmitButton>
          {mode === "create" ? "Crear indicador" : "Guardar cambios"}
        </SubmitButton>
      </div>
    </form>
  );
}
