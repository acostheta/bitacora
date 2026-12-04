"use client";

import { useActionState } from "react";

import { updateUserAction } from "@/features/usuarios/actions";
import type { UserFormState } from "@/features/usuarios/schema";
import { Alert } from "@/components/ui/alert";
import { Field } from "@/components/ui/label";
import { Select } from "@/components/ui/select";
import { SubmitButton } from "@/components/ui/submit-button";
import type { Profile, Subgrupo } from "@/lib/types";

type EquipoOption = Pick<
  Subgrupo,
  "id" | "nombre" | "unidad_id" | "es_sin_asignar"
>;

export function AdultUserForm({
  user,
  equipos,
}: {
  user: Profile;
  equipos: EquipoOption[];
}) {
  const [state, formAction] = useActionState<UserFormState, FormData>(
    updateUserAction,
    { error: null },
  );

  return (
    <form action={formAction} className="space-y-5">
      <input type="hidden" name="id" value={user.id} />

      {state.error ? <Alert tone="error">{state.error}</Alert> : null}
      {state.success ? <Alert tone="success">{state.success}</Alert> : null}

      <div className="grid gap-4 sm:grid-cols-2">
        <Field
          label="Estado"
          htmlFor="activo"
          hint="Un joven inactivo no puede subir evidencias."
        >
          <Select id="activo" name="activo" defaultValue={String(user.activo)}>
            <option value="true">Activo</option>
            <option value="false">Inactivo</option>
          </Select>
        </Field>

        <Field
          label="Pequeño equipo"
          htmlFor="subgrupo_id"
          hint="Al eliminar un equipo, sus jóvenes pasan a Sin asignar."
        >
          <Select
            id="subgrupo_id"
            name="subgrupo_id"
            defaultValue={user.subgrupo_id ?? equipos[0]?.id ?? ""}
          >
            {equipos.map((equipo) => (
              <option key={equipo.id} value={equipo.id}>
                {equipo.nombre}
                {equipo.es_sin_asignar ? " (por defecto)" : ""}
              </option>
            ))}
          </Select>
        </Field>
      </div>

      <div className="flex items-center justify-end border-t border-border pt-4">
        <SubmitButton pendingLabel="Guardando…">Guardar cambios</SubmitButton>
      </div>
    </form>
  );
}
