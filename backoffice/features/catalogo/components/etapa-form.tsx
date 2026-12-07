"use client";

import Link from "next/link";
import { useActionState } from "react";

import {
  createEtapaAction,
  updateEtapaAction,
} from "@/features/catalogo/actions";
import type { CatalogoFormState } from "@/features/catalogo/schema";
import { Alert } from "@/components/ui/alert";
import { buttonClasses } from "@/components/ui/button";
import { Field } from "@/components/ui/label";
import { Input } from "@/components/ui/input";
import { Select } from "@/components/ui/select";
import { SubmitButton } from "@/components/ui/submit-button";
import { Textarea } from "@/components/ui/textarea";
import type { Etapa, RamaCatalogo } from "@/lib/types";

export function EtapaForm({
  mode,
  rama,
  etapa,
  nextOrden,
}: {
  mode: "create" | "edit";
  rama: RamaCatalogo;
  etapa?: Etapa;
  nextOrden: number;
}) {
  const [state, formAction] = useActionState<CatalogoFormState, FormData>(
    mode === "create" ? createEtapaAction : updateEtapaAction,
    { error: null },
  );

  const isClan = rama === "clan";

  return (
    <form action={formAction} className="space-y-4">
      {mode === "create" ? (
        <input type="hidden" name="rama" value={rama} />
      ) : (
        <input type="hidden" name="id" value={etapa?.id ?? ""} />
      )}

      {state.error ? <Alert tone="error">{state.error}</Alert> : null}
      {state.success ? <Alert tone="success">{state.success}</Alert> : null}

      <div className="grid gap-4 sm:grid-cols-2">
        <Field
          label="Nombre"
          htmlFor="nombre"
          error={state.fieldErrors?.nombre}
        >
          <Input
            id="nombre"
            name="nombre"
            defaultValue={etapa?.nombre ?? ""}
            required
            autoComplete="off"
          />
        </Field>

        <Field
          label="Código"
          htmlFor="codigo"
          hint="Minúsculas, números y guion bajo."
          error={state.fieldErrors?.codigo}
        >
          <Input
            id="codigo"
            name="codigo"
            defaultValue={etapa?.codigo ?? ""}
            required
            autoComplete="off"
            placeholder="tropa_explorador"
          />
        </Field>
      </div>

      <div className="grid gap-4 sm:grid-cols-2">
        <Field
          label="Orden"
          htmlFor="orden"
          error={state.fieldErrors?.orden}
        >
          <Input
            id="orden"
            name="orden"
            type="number"
            min={1}
            defaultValue={etapa?.orden ?? nextOrden}
            required
          />
        </Field>

        <Field
          label="Máxima insignia"
          htmlFor="es_maxima_insignia"
          error={state.fieldErrors?.es_maxima_insignia}
        >
          <Select
            id="es_maxima_insignia"
            name="es_maxima_insignia"
            defaultValue={String(etapa?.es_maxima_insignia ?? false)}
          >
            <option value="false">No</option>
            <option value="true">Sí</option>
          </Select>
        </Field>
      </div>

      <Field
        label="Indicadores requeridos (IL)"
        htmlFor="indicadores_requeridos"
        hint="Cantidad de indicadores que el joven debe cumplir en esta etapa."
        error={state.fieldErrors?.indicadores_requeridos}
      >
        <Input
          id="indicadores_requeridos"
          name="indicadores_requeridos"
          type="number"
          min={0}
          defaultValue={etapa?.indicadores_requeridos ?? 0}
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
          defaultValue={etapa?.descripcion ?? ""}
          rows={3}
        />
      </Field>

      <Field
        label="Asset de insignia"
        htmlFor="insignia_asset"
        hint="Ruta lógica usada por la app, por ejemplo insignias/tropa/pionero.jpeg"
        error={state.fieldErrors?.insignia_asset}
      >
        <Input
          id="insignia_asset"
          name="insignia_asset"
          defaultValue={etapa?.insignia_asset ?? ""}
          autoComplete="off"
        />
      </Field>

      {isClan ? (
        <fieldset className="space-y-3 rounded-lg border border-border bg-muted/40 p-4">
          <legend className="px-1 text-xs font-semibold uppercase tracking-wide text-muted-foreground">
            Cuotas de la etapa
          </legend>
          <div className="grid gap-4 sm:grid-cols-3">
            <Field
              label="Básicas"
              htmlFor="basicos_requeridos"
              error={state.fieldErrors?.basicos_requeridos}
            >
              <Input
                id="basicos_requeridos"
                name="basicos_requeridos"
                type="number"
                min={0}
                defaultValue={etapa?.basicos_requeridos ?? 0}
              />
            </Field>
            <Field
              label="Opcionales"
              htmlFor="opcionales_requeridos"
              error={state.fieldErrors?.opcionales_requeridos}
            >
              <Input
                id="opcionales_requeridos"
                name="opcionales_requeridos"
                type="number"
                min={0}
                defaultValue={etapa?.opcionales_requeridos ?? 0}
              />
            </Field>
            <Field
              label="Personales"
              htmlFor="personales_requeridos"
              error={state.fieldErrors?.personales_requeridos}
            >
              <Input
                id="personales_requeridos"
                name="personales_requeridos"
                type="number"
                min={0}
                defaultValue={etapa?.personales_requeridos ?? 0}
              />
            </Field>
          </div>
        </fieldset>
      ) : (
        <>
          <input type="hidden" name="basicos_requeridos" value="0" />
          <input type="hidden" name="opcionales_requeridos" value="0" />
          <input type="hidden" name="personales_requeridos" value="0" />
        </>
      )}

      <div className="flex items-center justify-end gap-2 border-t border-border pt-4">
        <Link
          href={
            mode === "edit" && etapa
              ? `/catalogo/${rama}/${etapa.id}`
              : `/catalogo/${rama}`
          }
          className={buttonClasses({ variant: "ghost" })}
        >
          Cancelar
        </Link>
        <SubmitButton>
          {mode === "create" ? "Crear etapa" : "Guardar cambios"}
        </SubmitButton>
      </div>
    </form>
  );
}
