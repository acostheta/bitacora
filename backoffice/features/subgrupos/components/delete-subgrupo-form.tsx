"use client";

import { deleteSubgrupoAction } from "@/features/subgrupos/actions";
import { ConfirmSubmit } from "@/components/ui/confirm-submit";

export function DeleteSubgrupoForm({ id }: { id: string }) {
  return (
    <form action={deleteSubgrupoAction}>
      <input type="hidden" name="id" value={id} />
      <ConfirmSubmit
        message="¿Eliminar este subgrupo? Los jóvenes asignados quedarán sin subgrupo."
      >
        Eliminar subgrupo
      </ConfirmSubmit>
    </form>
  );
}
