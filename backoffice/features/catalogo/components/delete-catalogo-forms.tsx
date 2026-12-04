"use client";

import {
  deleteEtapaAction,
  deleteIndicadorAction,
  deletePruebaAction,
} from "@/features/catalogo/actions";
import { ConfirmSubmit } from "@/components/ui/confirm-submit";

export function DeleteEtapaForm({ id }: { id: string }) {
  return (
    <form action={deleteEtapaAction}>
      <input type="hidden" name="id" value={id} />
      <ConfirmSubmit message="¿Eliminar la etapa? También se eliminarán sus pruebas. Si hay evidencias, la operación se bloquea.">
        Eliminar etapa
      </ConfirmSubmit>
    </form>
  );
}

export function DeleteIndicadorForm({
  id,
  nombre,
}: {
  id: string;
  nombre: string;
}) {
  return (
    <form action={deleteIndicadorAction}>
      <input type="hidden" name="id" value={id} />
      <ConfirmSubmit
        message={`¿Eliminar el indicador "${nombre.slice(0, 80)}"? Esta acción no se puede deshacer.`}
      >
        Eliminar indicador
      </ConfirmSubmit>
    </form>
  );
}

export function DeletePruebaForm({
  id,
  nombre,
}: {
  id: string;
  nombre: string;
}) {
  return (
    <form action={deletePruebaAction}>
      <input type="hidden" name="id" value={id} />
      <ConfirmSubmit
        message={`¿Eliminar la prueba "${nombre}"? Si tiene evidencias, la operación se bloquea.`}
      >
        Eliminar prueba
      </ConfirmSubmit>
    </form>
  );
}
