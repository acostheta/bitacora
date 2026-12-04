"use client";

import Link from "next/link";
import { useActionState } from "react";

import {
  createUnidadAction,
  updateUnidadAction,
} from "@/features/unidades/actions";
import type { UnidadFormState } from "@/features/unidades/schema";
import { Alert } from "@/components/ui/alert";
import { buttonClasses } from "@/components/ui/button";
import { Field } from "@/components/ui/label";
import { Input } from "@/components/ui/input";
import { Select } from "@/components/ui/select";
import { SubmitButton } from "@/components/ui/submit-button";
import { RAMAS, RAMA_LABEL, type Unidad } from "@/lib/types";

export function UnidadForm({
  mode,
  unidad,
}: {
  mode: "create" | "edit";
  unidad?: Unidad;
}) {
  const [state, formAction] = useActionState<UnidadFormState, FormData>(
    mode === "create" ? createUnidadAction : updateUnidadAction,
    { error: null },
  );

  return (
    <form action={formAction} className="space-y-4">
      {mode === "edit" && unidad ? (
        <input type="hidden" name="id" value={unidad.id} />
      ) : null}

      {state.error ? <Alert tone="error">{state.error}</Alert> : null}
      {state.success ? <Alert tone="success">{state.success}</Alert> : null}

      <div className="grid gap-4 sm:grid-cols-2">
        <Field
          label="Nombre"
          htmlFor="nombre"
          error={state.fieldErrors?.nombre}
          hint="Ej. Tropa San Felipe"
        >
          <Input
            id="nombre"
            name="nombre"
            defaultValue={unidad?.nombre ?? ""}
            required
            autoComplete="off"
          />
        </Field>

        {mode === "create" ? (
          <Field label="Tipo" htmlFor="tipo" error={state.fieldErrors?.tipo}>
            <Select id="tipo" name="tipo" defaultValue="tropa">
              {RAMAS.map((rama) => (
                <option key={rama} value={rama}>
                  {RAMA_LABEL[rama]}
                </option>
              ))}
            </Select>
          </Field>
        ) : (
          <div className="space-y-1.5">
            <p className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">
              Tipo
            </p>
            <p className="flex h-10 items-center rounded-lg border border-border bg-muted px-3 text-sm">
              {unidad?.tipo ? RAMA_LABEL[unidad.tipo] : "Staff"} · el tipo no se
              puede cambiar
            </p>
          </div>
        )}
      </div>

      <div className="flex items-center justify-end gap-2 border-t border-border pt-4">
        <Link
          href={mode === "edit" && unidad ? `/unidades/${unidad.id}` : "/unidades"}
          className={buttonClasses({ variant: "ghost" })}
        >
          Cancelar
        </Link>
        <SubmitButton>
          {mode === "create" ? "Crear unidad" : "Guardar nombre"}
        </SubmitButton>
      </div>
    </form>
  );
}
