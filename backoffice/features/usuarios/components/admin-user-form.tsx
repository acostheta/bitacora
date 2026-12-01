"use client";

import Link from "next/link";
import { useActionState, useState } from "react";

import {
  createUserAction,
  updateUserAction,
} from "@/features/usuarios/actions";
import type { UserFormState } from "@/features/usuarios/schema";
import { Alert } from "@/components/ui/alert";
import { buttonClasses } from "@/components/ui/button";
import { Field } from "@/components/ui/label";
import { Input } from "@/components/ui/input";
import { Select } from "@/components/ui/select";
import { SubmitButton } from "@/components/ui/submit-button";
import {
  RAMAS,
  RAMA_LABEL,
  ROLES,
  ROL_LABEL,
  type Profile,
  type Rama,
  type Subgrupo,
} from "@/lib/types";

type SubgrupoOption = Pick<Subgrupo, "id" | "nombre" | "tipo" | "rama">;

export function AdminUserForm({
  mode,
  user,
  subgrupos,
}: {
  mode: "create" | "edit";
  user?: Profile;
  subgrupos: SubgrupoOption[];
}) {
  const [state, formAction] = useActionState<UserFormState, FormData>(
    mode === "create" ? createUserAction : updateUserAction,
    { error: null },
  );

  const [rol, setRol] = useState(user?.rol ?? "joven");
  const [rama, setRama] = useState<Rama | "">(user?.rama ?? "");
  const [subgrupoId, setSubgrupoId] = useState(user?.subgrupo_id ?? "");

  const showRama = rol !== "admin";
  const showSubgrupo =
    rol === "joven" && (rama === "tropa" || rama === "comunidad");
  const ramaSubgrupos = subgrupos.filter((item) => item.rama === rama);

  return (
    <form action={formAction} className="space-y-5">
      {mode === "edit" && user ? (
        <input type="hidden" name="id" value={user.id} />
      ) : null}

      {state.error ? <Alert tone="error">{state.error}</Alert> : null}
      {state.success ? <Alert tone="success">{state.success}</Alert> : null}

      <div className="grid gap-4 sm:grid-cols-2">
        <Field
          label="Nombres"
          htmlFor="nombres"
          error={state.fieldErrors?.nombres}
        >
          <Input
            id="nombres"
            name="nombres"
            defaultValue={user?.nombres ?? ""}
            required
            autoComplete="off"
          />
        </Field>

        <Field
          label="Apellidos"
          htmlFor="apellidos"
          error={state.fieldErrors?.apellidos}
        >
          <Input
            id="apellidos"
            name="apellidos"
            defaultValue={user?.apellidos ?? ""}
            autoComplete="off"
          />
        </Field>
      </div>

      <div className="grid gap-4 sm:grid-cols-2">
        <Field label="Email" htmlFor="email" error={state.fieldErrors?.email}>
          <Input
            id="email"
            name="email"
            type="email"
            defaultValue={user?.email ?? ""}
            required
            autoComplete="off"
          />
        </Field>

        <Field
          label="Fecha de nacimiento"
          htmlFor="fecha_nacimiento"
          hint="Opcional"
          error={state.fieldErrors?.fecha_nacimiento}
        >
          <Input
            id="fecha_nacimiento"
            name="fecha_nacimiento"
            type="date"
            defaultValue={user?.fecha_nacimiento ?? ""}
          />
        </Field>
      </div>

      <div className="grid gap-4 sm:grid-cols-2">
        <Field label="Rol" htmlFor="rol" error={state.fieldErrors?.rol}>
          <Select
            id="rol"
            name="rol"
            value={rol}
            onChange={(event) => {
              const next = event.target.value as typeof rol;
              setRol(next);
              if (next === "admin") {
                setRama("");
                setSubgrupoId("");
              }
              if (next === "adulto") {
                setSubgrupoId("");
              }
            }}
          >
            {ROLES.map((value) => (
              <option key={value} value={value}>
                {ROL_LABEL[value]}
              </option>
            ))}
          </Select>
        </Field>

        <Field
          label="Estado"
          htmlFor="activo"
          error={state.fieldErrors?.activo}
          hint={
            rol === "joven"
              ? "Un joven inactivo no puede subir evidencias."
              : undefined
          }
        >
          <Select
            id="activo"
            name="activo"
            defaultValue={String(user?.activo ?? false)}
          >
            <option value="true">Activo</option>
            <option value="false">Inactivo</option>
          </Select>
        </Field>
      </div>

      {showRama ? (
        <div className="grid gap-4 sm:grid-cols-2">
          <Field
            label="Rama"
            htmlFor="rama"
            error={state.fieldErrors?.rama}
            hint={
              rol === "adulto"
                ? "El adulto solo ve jóvenes y evidencias de esta rama."
                : "Podés dejarla vacía si el joven todavía no tiene rama."
            }
          >
            <Select
              id="rama"
              name="rama"
              value={rama}
              onChange={(event) => {
                const next = event.target.value as Rama | "";
                setRama(next);
                setSubgrupoId("");
              }}
            >
              <option value="">Sin rama</option>
              {RAMAS.map((value) => (
                <option key={value} value={value}>
                  {RAMA_LABEL[value]}
                </option>
              ))}
            </Select>
          </Field>

          {showSubgrupo ? (
            <Field
              label="Subgrupo"
              htmlFor="subgrupo_id"
              error={state.fieldErrors?.subgrupo_id}
              hint={
                rama === "tropa"
                  ? "Patrulla del joven."
                  : "Equipo del joven."
              }
            >
              <Select
                id="subgrupo_id"
                name="subgrupo_id"
                value={subgrupoId}
                onChange={(event) => setSubgrupoId(event.target.value)}
              >
                <option value="">Sin asignar</option>
                {ramaSubgrupos.map((subgrupo) => (
                  <option key={subgrupo.id} value={subgrupo.id}>
                    {subgrupo.nombre}
                  </option>
                ))}
              </Select>
            </Field>
          ) : (
            <input type="hidden" name="subgrupo_id" value="" />
          )}
        </div>
      ) : (
        <>
          <input type="hidden" name="rama" value="" />
          <input type="hidden" name="subgrupo_id" value="" />
        </>
      )}

      {mode === "create" ? (
        <Field
          label="Contraseña temporal"
          htmlFor="password"
          hint="Mínimo 8 caracteres. Compartila por un canal seguro."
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
      ) : null}

      <div className="flex items-center justify-end gap-2 border-t border-border pt-4">
        <Link
          href={
            mode === "edit" && user ? `/usuarios/${user.id}` : "/usuarios"
          }
          className={buttonClasses({ variant: "ghost" })}
        >
          Cancelar
        </Link>
        <SubmitButton pendingLabel="Guardando…">
          {mode === "create" ? "Crear usuario" : "Guardar cambios"}
        </SubmitButton>
      </div>
    </form>
  );
}
