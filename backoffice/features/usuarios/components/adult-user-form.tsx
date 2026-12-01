"use client";

import { useActionState } from "react";

import { updateUserAction } from "@/features/usuarios/actions";
import type { UserFormState } from "@/features/usuarios/schema";
import { Alert } from "@/components/ui/alert";
import { Field } from "@/components/ui/label";
import { Select } from "@/components/ui/select";
import { SubmitButton } from "@/components/ui/submit-button";
import type { Profile, Subgrupo } from "@/lib/types";

type SubgrupoOption = Pick<Subgrupo, "id" | "nombre" | "tipo" | "rama">;

export function AdultUserForm({
  user,
  subgrupos,
}: {
  user: Profile;
  subgrupos: SubgrupoOption[];
}) {
  const [state, formAction] = useActionState<UserFormState, FormData>(
    updateUserAction,
    { error: null },
  );

  const admiteSubgrupo = user.rama === "tropa" || user.rama === "comunidad";
  const options = subgrupos.filter((item) => item.rama === user.rama);

  return (
    <form action={formAction} className="space-y-5">
      <input type="hidden" name="id" value={user.id} />
      {admiteSubgrupo ? null : (
        <input type="hidden" name="subgrupo_id" value="" />
      )}

      {state.error ? <Alert tone="error">{state.error}</Alert> : null}
      {state.success ? <Alert tone="success">{state.success}</Alert> : null}

      <div className="grid gap-4 sm:grid-cols-2">
        <Field
          label="Estado"
          htmlFor="activo"
          hint="Un joven inactivo no puede subir evidencias."
        >
          <Select
            id="activo"
            name="activo"
            defaultValue={String(user.activo)}
          >
            <option value="true">Activo</option>
            <option value="false">Inactivo</option>
          </Select>
        </Field>

        {admiteSubgrupo ? (
          <Field label="Subgrupo" htmlFor="subgrupo_id">
            <Select
              id="subgrupo_id"
              name="subgrupo_id"
              defaultValue={user.subgrupo_id ?? ""}
            >
              <option value="">Sin asignar</option>
              {options.map((subgrupo) => (
                <option key={subgrupo.id} value={subgrupo.id}>
                  {subgrupo.nombre}
                </option>
              ))}
            </Select>
          </Field>
        ) : null}
      </div>

      <div className="flex items-center justify-end border-t border-border pt-4">
        <SubmitButton pendingLabel="Guardando…">Guardar cambios</SubmitButton>
      </div>
    </form>
  );
}
