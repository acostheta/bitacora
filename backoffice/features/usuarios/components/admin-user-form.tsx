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
  RAMA_LABEL,
  ROLES,
  ROL_LABEL,
  liderLabel,
  puedeSerLider,
  type Profile,
  type Rama,
  type Subgrupo,
  type Unidad,
} from "@/lib/types";

type UnidadOption = Pick<Unidad, "id" | "nombre" | "tipo" | "es_staff">;
type EquipoOption = Pick<
  Subgrupo,
  "id" | "nombre" | "unidad_id" | "es_sin_asignar"
>;

export function AdminUserForm({
  mode,
  user,
  unidades,
  equipos,
}: {
  mode: "create" | "edit";
  user?: Profile;
  unidades: UnidadOption[];
  equipos: EquipoOption[];
}) {
  const [state, formAction] = useActionState<UserFormState, FormData>(
    mode === "create" ? createUserAction : updateUserAction,
    { error: null },
  );

  const [rol, setRol] = useState<Profile["rol"]>(user?.rol ?? "joven");
  const [unidadId, setUnidadId] = useState(
    user?.unidad_id ??
      unidades.find((unidad) => !unidad.es_staff)?.id ??
      unidades[0]?.id ??
      "",
  );
  const [equipoId, setEquipoId] = useState(user?.subgrupo_id ?? "");
  const [esLider, setEsLider] = useState(user?.es_lider ?? false);

  const unidad = unidades.find((item) => item.id === unidadId) ?? null;
  const equiposUnidad = equipos.filter(
    (equipo) => equipo.unidad_id === unidadId,
  );
  const equipoPorDefecto =
    equiposUnidad.find((equipo) => equipo.es_sin_asignar)?.id ?? "";
  const muestraEquipo = rol === "joven";
  const muestraLider =
    rol === "joven" && unidad != null && puedeSerLider(unidad.tipo);

  function cambiarRol(next: Profile["rol"]) {
    setRol(next);
    setEsLider(false);

    if (next === "admin") {
      const staff = unidades.find((item) => item.es_staff);
      setUnidadId(staff?.id ?? "");
      setEquipoId("");
      return;
    }

    if (unidad?.es_staff) {
      const primera = unidades.find((item) => !item.es_staff);
      setUnidadId(primera?.id ?? "");
      setEquipoId("");
      return;
    }

    if (next !== "joven") setEquipoId("");
  }

  function cambiarUnidad(nextId: string) {
    setUnidadId(nextId);
    setEsLider(false);
    const siguiente = unidades.find((item) => item.id === nextId);
    if (rol === "admin" && !siguiente?.es_staff) {
      const staff = unidades.find((item) => item.es_staff);
      setUnidadId(staff?.id ?? "");
      setEquipoId("");
      return;
    }
    if (rol === "joven") {
      const defecto =
        equipos.find(
          (equipo) =>
            equipo.unidad_id === nextId && equipo.es_sin_asignar,
        )?.id ?? "";
      setEquipoId(defecto);
    }
  }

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
            onChange={(event) =>
              cambiarRol(event.target.value as Profile["rol"])
            }
          >
            {ROLES.map((value) => (
              <option key={value} value={value}>
                {ROL_LABEL[value]}
              </option>
            ))}
          </Select>
        </Field>

        <Field label="Estado" htmlFor="activo" error={state.fieldErrors?.activo}>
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

      <div className="grid gap-4 sm:grid-cols-2">
        <Field
          label="Unidad"
          htmlFor="unidad_id"
          error={state.fieldErrors?.unidad_id}
          hint={
            rol === "admin"
              ? "Los administradores viven en Staff."
              : undefined
          }
        >
          <Select
            id="unidad_id"
            name="unidad_id"
            value={unidadId}
            onChange={(event) => cambiarUnidad(event.target.value)}
          >
            <option value="">Elige una unidad</option>
            {unidades.map((item) => (
              <option key={item.id} value={item.id}>
                {item.es_staff
                  ? "Staff (privada)"
                  : `${item.nombre} · ${item.tipo ? RAMA_LABEL[item.tipo] : "Sin rama"}`}
              </option>
            ))}
          </Select>
        </Field>

        {muestraEquipo ? (
          <Field
            label="Pequeño equipo"
            htmlFor="subgrupo_id"
            error={state.fieldErrors?.subgrupo_id}
            hint={
              unidad?.tipo === "tropa"
                ? "Patrulla del joven."
                : "Equipo del joven."
            }
          >
            <Select
              id="subgrupo_id"
              name="subgrupo_id"
              value={equipoId || equipoPorDefecto}
              onChange={(event) => setEquipoId(event.target.value)}
            >
              {equiposUnidad.map((equipo) => (
                <option key={equipo.id} value={equipo.id}>
                  {equipo.nombre}
                  {equipo.es_sin_asignar ? " (por defecto)" : ""}
                </option>
              ))}
            </Select>
          </Field>
        ) : (
          <input type="hidden" name="subgrupo_id" value="" />
        )}
      </div>

      {muestraLider ? (
        <Field
          label={`Liderazgo · ${liderLabel(unidad?.tipo)}`}
          htmlFor="es_lider"
          error={state.fieldErrors?.es_lider}
          hint={`Un joven de ${unidad?.tipo ? RAMA_LABEL[unidad.tipo] : ""} con liderazgo puede ver su pequeño equipo en el backoffice.`}
        >
          <Select
            id="es_lider"
            name="es_lider"
            value={String(esLider)}
            onChange={(event) => setEsLider(event.target.value === "true")}
          >
            <option value="false">No</option>
            <option value="true">Sí, {liderLabel(unidad?.tipo as Rama)}</option>
          </Select>
        </Field>
      ) : (
        <input type="hidden" name="es_lider" value="false" />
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
          href={mode === "edit" && user ? `/usuarios/${user.id}` : "/usuarios"}
          className={buttonClasses({ variant: "ghost" })}
        >
          Cancelar
        </Link>
        <SubmitButton>
          {mode === "create" ? "Crear usuario" : "Guardar cambios"}
        </SubmitButton>
      </div>
    </form>
  );
}
