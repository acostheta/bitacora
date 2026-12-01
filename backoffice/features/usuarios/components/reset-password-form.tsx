"use client";

import { useActionState } from "react";

import { resetPasswordAction } from "@/features/usuarios/actions";
import type { UserFormState } from "@/features/usuarios/schema";
import { Alert } from "@/components/ui/alert";
import { Field } from "@/components/ui/label";
import { Input } from "@/components/ui/input";
import { SubmitButton } from "@/components/ui/submit-button";

export function ResetPasswordForm({ userId }: { userId: string }) {
  const [state, formAction] = useActionState<UserFormState, FormData>(
    resetPasswordAction,
    { error: null },
  );

  return (
    <form action={formAction} className="space-y-4">
      <input type="hidden" name="id" value={userId} />

      {state.error ? <Alert tone="error">{state.error}</Alert> : null}
      {state.success ? <Alert tone="success">{state.success}</Alert> : null}

      <Field
        label="Nueva contraseña temporal"
        htmlFor="password"
        hint="Mínimo 8 caracteres. No se guarda en el registro de auditoría."
        error={state.fieldErrors?.password}
      >
        <Input
          id="password"
          name="password"
          type="text"
          autoComplete="new-password"
          required
        />
      </Field>

      <div className="flex justify-end">
        <SubmitButton variant="outline" pendingLabel="Actualizando…">
          Actualizar contraseña
        </SubmitButton>
      </div>
    </form>
  );
}
