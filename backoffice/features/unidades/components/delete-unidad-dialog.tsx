"use client";

import { useState } from "react";
import { Trash2, X } from "lucide-react";

import { deleteUnidadAction } from "@/features/unidades/actions";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { SubmitButton } from "@/components/ui/submit-button";

export function DeleteUnidadDialog({
  id,
  nombre,
}: {
  id: string;
  nombre: string;
}) {
  const [open, setOpen] = useState(false);
  const [confirmacion, setConfirmacion] = useState("");
  const coincide = confirmacion.trim() === nombre.trim();

  return (
    <>
      <Button
        variant="danger"
        size="sm"
        onClick={(event) => {
          event.stopPropagation();
          setOpen(true);
        }}
      >
        <Trash2 className="h-3.5 w-3.5" />
        Eliminar
      </Button>

      {open ? (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/40 p-4"
          onClick={(event) => {
            event.stopPropagation();
            setOpen(false);
          }}
          role="presentation"
        >
          <div
            role="dialog"
            aria-modal="true"
            aria-labelledby="delete-unidad-title"
            className="w-full max-w-md rounded-xl border border-border bg-card p-5 shadow-xl"
            onClick={(event) => event.stopPropagation()}
          >
            <div className="flex items-start justify-between gap-3">
              <div>
                <h2
                  id="delete-unidad-title"
                  className="text-base font-semibold"
                >
                  Eliminar unidad
                </h2>
                <p className="mt-1 text-sm text-muted-foreground">
                  Esta acción no se puede deshacer. Solo se permite si la unidad
                  no tiene miembros.
                </p>
              </div>
              <Button
                variant="ghost"
                size="icon"
                aria-label="Cerrar"
                onClick={() => setOpen(false)}
              >
                <X className="h-4 w-4" />
              </Button>
            </div>

            <div className="mt-4 space-y-2">
              <p className="text-sm">
                Para confirmar, escribí el nombre{" "}
                <strong>{nombre}</strong>:
              </p>
              <Input
                value={confirmacion}
                onChange={(event) => setConfirmacion(event.target.value)}
                placeholder={nombre}
                autoFocus
              />
            </div>

            <form action={deleteUnidadAction} className="mt-5 flex justify-end gap-2">
              <input type="hidden" name="id" value={id} />
              <Button
                type="button"
                variant="ghost"
                onClick={() => setOpen(false)}
              >
                Cancelar
              </Button>
              <SubmitButton
                variant="danger"
                disabled={!coincide}
                pendingLabel="Eliminando…"
              >
                Eliminar definitivamente
              </SubmitButton>
            </form>
          </div>
        </div>
      ) : null}
    </>
  );
}
