"use client";

import Link from "next/link";
import { useActionState } from "react";

import {
  createPruebaAction,
  updatePruebaAction,
} from "@/features/catalogo/actions";
import type { CatalogoFormState } from "@/features/catalogo/schema";
import { Alert } from "@/components/ui/alert";
import { buttonClasses } from "@/components/ui/button";
import { Field } from "@/components/ui/label";
import { Input } from "@/components/ui/input";
import { Select } from "@/components/ui/select";
import { SubmitButton } from "@/components/ui/submit-button";
import { Textarea } from "@/components/ui/textarea";
import { TIPO_PRUEBA_LABEL, TIPOS_PRUEBA, type Prueba, type RamaCatalogo } from "@/lib/types";

export function PruebaForm({
  mode,
  rama,
  etapaId,
  prueba,
  nextOrden,
  nextGrupoOrden,
}: {
  mode: "create" | "edit";
  rama: RamaCatalogo;
  etapaId: string;
  prueba?: Prueba;
  nextOrden: number;
  nextGrupoOrden: number;
}) {
  const [state, formAction] = useActionState<CatalogoFormState, FormData>(
    mode === "create" ? createPruebaAction : updatePruebaAction,
    { error: null },
  );

  return (
    <form action={formAction} className="space-y-4">
      <input type="hidden" name="etapa_id" value={etapaId} />
      <input type="hidden" name="rama" value={rama} />
      {mode === "edit" ? (
        <input type="hidden" name="id" value={prueba?.id ?? ""} />
      ) : null}

      {state.error ? <Alert tone="error">{state.error}</Alert> : null}
      {state.success ? <Alert tone="success">{state.success}</Alert> : null}

      <div className="grid gap-4 sm:grid-cols-2">
        <Field label="Grupo" htmlFor="grupo" error={state.fieldErrors?.grupo}>
          <Input
            id="grupo"
            name="grupo"
            defaultValue={prueba?.grupo ?? ""}
            required
            autoComplete="off"
          />
        </Field>

        <Field
          label="Orden del grupo"
          htmlFor="grupo_orden"
          error={state.fieldErrors?.grupo_orden}
        >
          <Input
            id="grupo_orden"
            name="grupo_orden"
            type="number"
            min={1}
            defaultValue={prueba?.grupo_orden ?? nextGrupoOrden}
            required
          />
        </Field>
      </div>

      <Field label="Nombre" htmlFor="nombre" error={state.fieldErrors?.nombre}>
        <Input
          id="nombre"
          name="nombre"
          defaultValue={prueba?.nombre ?? ""}
          required
          autoComplete="off"
        />
      </Field>

      <Field
        label="Descripción"
        htmlFor="descripcion"
        error={state.fieldErrors?.descripcion}
      >
        <Textarea
          id="descripcion"
          name="descripcion"
          defaultValue={prueba?.descripcion ?? ""}
          rows={4}
          required
        />
      </Field>

      <div className="grid gap-4 sm:grid-cols-3">
        <Field label="Tipo" htmlFor="tipo" error={state.fieldErrors?.tipo}>
          <Select
            id="tipo"
            name="tipo"
            defaultValue={prueba?.tipo ?? "basico"}
          >
            {TIPOS_PRUEBA.map((tipo) => (
              <option key={tipo} value={tipo}>
                {TIPO_PRUEBA_LABEL[tipo]}
              </option>
            ))}
          </Select>
        </Field>

        <Field label="Orden" htmlFor="orden" error={state.fieldErrors?.orden}>
          <Input
            id="orden"
            name="orden"
            type="number"
            min={1}
            defaultValue={prueba?.orden ?? nextOrden}
            required
          />
        </Field>

        <Field
          label="Opcionales requeridas"
          htmlFor="grupo_minimo"
          hint="0 = solo básicas."
          error={state.fieldErrors?.grupo_minimo}
        >
          <Input
            id="grupo_minimo"
            name="grupo_minimo"
            type="number"
            min={0}
            defaultValue={prueba?.grupo_minimo ?? 0}
          />
        </Field>
      </div>

      <div className="flex items-center justify-end gap-2 border-t border-border pt-4">
        <Link
          href={
            mode === "edit" && prueba
              ? `/catalogo/${rama}/${etapaId}/${prueba.id}`
              : `/catalogo/${rama}/${etapaId}`
          }
          className={buttonClasses({ variant: "ghost" })}
        >
          Cancelar
        </Link>
        <SubmitButton>
          {mode === "create" ? "Crear prueba" : "Guardar cambios"}
        </SubmitButton>
      </div>
    </form>
  );
}
