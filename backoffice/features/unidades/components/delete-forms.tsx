"use client";

import {
  deleteEquipoAction,
  deleteUnidadAction,
} from "@/features/unidades/actions";
import { ConfirmSubmit } from "@/components/ui/confirm-submit";

export function DeleteUnidadForm({ id }: { id: string }) {
  return (
    <form action={deleteUnidadAction}>
      <input type="hidden" name="id" value={id} />
      <ConfirmSubmit message="¿Eliminar la unidad? Solo se permite si no tiene miembros.">
        Eliminar unidad
      </ConfirmSubmit>
    </form>
  );
}

export function DeleteEquipoForm({
  id,
  nombre,
}: {
  id: string;
  nombre: string;
}) {
  return (
    <form action={deleteEquipoAction}>
      <input type="hidden" name="id" value={id} />
      <ConfirmSubmit
        message={`¿Eliminar el equipo "${nombre}"? Sus jóvenes pasan a "Sin asignar".`}
      >
        Eliminar equipo
      </ConfirmSubmit>
    </form>
  );
}
