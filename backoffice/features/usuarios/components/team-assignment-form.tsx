"use client";

import { useActionState, useRef } from "react";

import { Select } from "@/components/ui/select";
import { assignTeamAction } from "@/features/usuarios/actions";
import type { UserFormState } from "@/features/usuarios/schema";

export type TeamOption = {
  id: string;
  nombre: string;
  esSinAsignar: boolean;
};

export function TeamAssignmentForm({
  userId,
  teamId,
  teams,
}: {
  userId: string;
  teamId: string;
  teams: TeamOption[];
}) {
  const [state, formAction, pending] = useActionState<UserFormState, FormData>(
    assignTeamAction,
    { error: null },
  );
  const formRef = useRef<HTMLFormElement>(null);

  return (
    <form ref={formRef} action={formAction} className="min-w-[150px] space-y-1">
      <input type="hidden" name="id" value={userId} />
      <Select
        name="subgrupo_id"
        defaultValue={teamId}
        disabled={pending}
        onChange={() => formRef.current?.requestSubmit()}
        aria-label="Asignar equipo"
        className="h-8 text-xs"
      >
        {!teamId ? <option value="">Elige equipo</option> : null}
        {teams.map((team) => (
          <option key={team.id} value={team.id}>
            {team.nombre}
            {team.esSinAsignar ? " (por defecto)" : ""}
          </option>
        ))}
      </Select>
      {state.error ? (
        <p className="text-[11px] text-red-600">{state.error}</p>
      ) : null}
      {state.success ? (
        <p className="text-[11px] text-emerald-600">{state.success}</p>
      ) : null}
      <button type="submit" className="sr-only">
        Guardar equipo
      </button>
    </form>
  );
}
