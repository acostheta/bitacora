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
import {
  DIAS_SEMANA,
  DIA_SEMANA_LABEL,
  TIPOS_UNIDAD,
  TIPO_UNIDAD_LABEL,
  tipoUnidad,
  type Unidad,
} from "@/lib/types";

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

  const diaReunion = unidad?.dia_reunion ?? "sabado";
  const horaReunion = unidad?.hora_reunion?.slice(0, 5) ?? "";

  return (
    <form action={formAction} className="space-y-4">
      {mode === "edit" && unidad ? (
        <input type="hidden" name="id" value={unidad.id} />
      ) : null}

      {state.error ? <Alert tone="error">{state.error}</Alert> : null}
      {state.success ? <Alert tone="success">{state.success}</Alert> : null}

      <div className="grid gap-4 sm:grid-cols-2">
        {mode === "create" ? (
          <Field
            label="Unidad"
            htmlFor="tipo"
            error={state.fieldErrors?.tipo}
            hint="Manada, Tropa, Comunidad, Clan o Soporte."
          >
            <Select id="tipo" name="tipo" defaultValue="tropa">
              {TIPOS_UNIDAD.map((tipo) => (
                <option key={tipo} value={tipo}>
                  {TIPO_UNIDAD_LABEL[tipo]}
                </option>
              ))}
            </Select>
          </Field>
        ) : (
          <div className="space-y-1.5">
            <p className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">
              Unidad
            </p>
            <p className="flex h-10 items-center rounded-lg border border-border bg-muted px-3 text-sm">
              {unidad ? TIPO_UNIDAD_LABEL[tipoUnidad(unidad)] : "—"} · no se puede
              cambiar
            </p>
          </div>
        )}

        <Field
          label="Nombre"
          htmlFor="nombre"
          error={state.fieldErrors?.nombre}
          hint="Solo el nombre; se muestra como «Tropa Moriche»."
        >
          <Input
            id="nombre"
            name="nombre"
            defaultValue={unidad?.nombre ?? ""}
            required
            autoComplete="off"
          />
        </Field>
      </div>

      <div className="grid gap-4 sm:grid-cols-2">
        <div className="sm:col-span-2">
          <Field
            label="Lugar de reunión"
            htmlFor="lugar_reunion"
            error={state.fieldErrors?.lugar_reunion}
            hint="Ej. Casa scout, colegio, parque."
          >
            <Input
              id="lugar_reunion"
              name="lugar_reunion"
              defaultValue={unidad?.lugar_reunion ?? ""}
              maxLength={120}
              autoComplete="off"
            />
          </Field>
        </div>

        <Field
          label="Hora de reunión"
          htmlFor="hora_reunion"
          error={state.fieldErrors?.hora_reunion}
        >
          <Input
            id="hora_reunion"
            name="hora_reunion"
            type="time"
            defaultValue={horaReunion}
            step={300}
          />
        </Field>

        <Field
          label="Día de reunión"
          htmlFor="dia_reunion"
          error={state.fieldErrors?.dia_reunion}
        >
          <Select id="dia_reunion" name="dia_reunion" defaultValue={diaReunion}>
            {DIAS_SEMANA.map((dia) => (
              <option key={dia} value={dia}>
                {DIA_SEMANA_LABEL[dia]}
              </option>
            ))}
          </Select>
        </Field>
      </div>

      <div className="flex items-center justify-end gap-2 border-t border-border pt-4">
        <Link
          href={mode === "edit" && unidad ? `/unidades/${unidad.id}` : "/unidades"}
          className={buttonClasses({ variant: "ghost" })}
        >
          Cancelar
        </Link>
        <SubmitButton>
          {mode === "create" ? "Crear unidad" : "Guardar cambios"}
        </SubmitButton>
      </div>
    </form>
  );
}
