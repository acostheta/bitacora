"use client";

import Link from "next/link";
import { useActionState, useState } from "react";

import {
  createSubgrupoAction,
  updateSubgrupoAction,
} from "@/features/subgrupos/actions";
import type { SubgrupoFormState } from "@/features/subgrupos/schema";
import { Alert } from "@/components/ui/alert";
import { buttonClasses } from "@/components/ui/button";
import { Field } from "@/components/ui/label";
import { Input } from "@/components/ui/input";
import { Select } from "@/components/ui/select";
import { SubmitButton } from "@/components/ui/submit-button";
import type { Rama, Subgrupo } from "@/lib/types";

export function SubgrupoForm({
  mode,
  subgrupo,
  allowedRama,
}: {
  mode: "create" | "edit";
  subgrupo?: Subgrupo;
  allowedRama: "tropa" | "comunidad" | null;
}) {
  const [state, formAction] = useActionState<SubgrupoFormState, FormData>(
    mode === "create" ? createSubgrupoAction : updateSubgrupoAction,
    { error: null },
  );

  const [rama, setRama] = useState<"tropa" | "comunidad">(
    subgrupo?.rama === "comunidad"
      ? "comunidad"
      : subgrupo?.rama === "tropa"
        ? "tropa"
        : allowedRama ?? "tropa",
  );

  return (
    <form action={formAction} className="space-y-4">
      {mode === "edit" && subgrupo ? (
        <input type="hidden" name="id" value={subgrupo.id} />
      ) : null}

      {allowedRama ? (
        <input type="hidden" name="rama" value={allowedRama} />
      ) : null}

      {state.error ? <Alert tone="error">{state.error}</Alert> : null}
      {state.success ? <Alert tone="success">{state.success}</Alert> : null}

      <div className="grid gap-4 sm:grid-cols-2">
        <Field
          label="Nombre"
          htmlFor="nombre"
          error={state.fieldErrors?.nombre}
          hint={rama === "tropa" ? "Ej. Patrulla Halcón" : "Ej. Equipo Azul"}
        >
          <Input
            id="nombre"
            name="nombre"
            defaultValue={subgrupo?.nombre ?? ""}
            required
            autoComplete="off"
          />
        </Field>

        {allowedRama ? (
          <div className="space-y-1.5">
            <p className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">
              Rama
            </p>
            <p className="flex h-10 items-center rounded-lg border border-border bg-muted px-3 text-sm">
              {allowedRama === "tropa" ? "Tropa · Patrulla" : "Comunidad · Equipo"}
            </p>
          </div>
        ) : (
          <Field label="Rama" htmlFor="rama" error={state.fieldErrors?.rama}>
            <Select
              id="rama"
              name="rama"
              value={rama}
              onChange={(event) =>
                setRama(event.target.value as "tropa" | "comunidad")
              }
            >
              <option value="tropa">Tropa · Patrulla</option>
              <option value="comunidad">Comunidad · Equipo</option>
            </Select>
          </Field>
        )}
      </div>

      <div className="flex items-center justify-end gap-2 border-t border-border pt-4">
        <Link
          href={mode === "edit" && subgrupo ? `/subgrupos/${subgrupo.id}` : "/subgrupos"}
          className={buttonClasses({ variant: "ghost" })}
        >
          Cancelar
        </Link>
        <SubmitButton>
          {mode === "create" ? "Crear subgrupo" : "Guardar cambios"}
        </SubmitButton>
      </div>
    </form>
  );
}

export function subgrupoRamaLabel(rama: Rama) {
  return rama === "tropa" ? "Tropa" : rama === "comunidad" ? "Comunidad" : rama;
}
